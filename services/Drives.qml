pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/**
 * USB sticks, cards and disks that come and go: tells you about new ones, opens them, and
 * makes them safe to unplug. udisks does the work. Waiting costs one tiny process.
 */
Singleton {
    id: root

    // { path, name, size, mounted: "" or a folder, locked, disk }
    property var list: []
    property list<string> known: []
    property bool first: true

    function refresh(): void {
        lister.running = true;
    }

    /** Makes it readable, and opens it in the file manager if you like. */
    function mount(drive, open: bool): void {
        if (drive.locked)
            return Apps.terminal(["udisksctl", "unlock", "-b", drive.path], true);    // it asks for the password there
        worker.createObject(root, { open, drive, command: ["udisksctl", "mount", "--no-user-interaction", "-b", drive.path] });
    }

    /** Writes everything that is left, then turns the drive off. */
    function eject(drive): void {
        const all = list.filter(d => d.disk === drive.disk);
        worker.createObject(root, { eject: true, drive, command: ["sh", "-c", `
            disk=$1; shift
            for part; do udisksctl unmount --no-user-interaction -b "$part" || exit; done
            udisksctl power-off --no-user-interaction -b "$disk" || true`, "sh", drive.disk, ...all.filter(d => d.mounted).map(d => d.path)] });
    }

    function open(drive): void {
        if (drive.mounted)
            Apps.openWith(drive.mounted);
        else
            mount(drive, true);
    }

    Component {
        id: worker

        Process {
            id: work
            property var drive
            property bool open: false
            property bool eject: false

            running: true
            environment: ({ LC_ALL: "C.UTF-8" })
            stdout: StdioCollector { id: said }
            stderr: StdioCollector { id: failed }
            onExited: code => {
                if (code !== 0) {
                    const why = failed.text;
                    Quickshell.execDetached(["notify-send", "--app-name=Drives", "--icon=drive-removable-media", "--urgency=critical", "--", work.eject ? `${work.drive.name} is still in use` : `Could not open ${work.drive.name}`,
                        /target is busy/i.test(why) ? "Close the programs that use it, then try again" : why.trim().split("\n").pop().replace(/^.*GDBus\.Error:[\w.]+: /, "").slice(0, 200)]);
                } else if (work.eject) {
                    Quickshell.execDetached(["notify-send", "--app-name=Drives", "--icon=drive-removable-media", "--", `${work.drive.name} can be unplugged`]);
                } else if (work.open) {
                    const place = said.text.match(/ at (\/.*?)\.?\s*$/);
                    if (place)
                        Apps.openWith(place[1]);
                }
                root.refresh();
                destroy();
            }
        }
    }

    Process {
        // One line for each change of a drive
        running: Config.drives.watch
        command: ["udevadm", "monitor", "--udev", "--subsystem-match=block"]
        stdout: SplitParser {
            onRead: settle.restart()
        }
    }

    Timer {
        id: settle
        interval: 600
        onTriggered: root.refresh()
    }

    Component.onCompleted: {
        if (Config.drives.watch)
            refresh();
    }

    Process {
        id: lister
        command: ["lsblk", "--json", "--bytes", "-o", "PATH,LABEL,PARTLABEL,SIZE,FSTYPE,MOUNTPOINT,HOTPLUG,RM,TYPE,VENDOR,MODEL,PKNAME,TRAN"]
        stdout: StdioCollector {
            onStreamFinished: {
                let disks = [];
                try {
                    disks = JSON.parse(text).blockdevices;
                } catch (e) {
                    return;
                }
                const found = [];
                const look = (d, disk) => {
                    const outside = disk.hotplug || disk.rm || disk.tran === "usb";
                    if (outside && d.fstype && !/^(swap|LVM2_member|linux_raid_member)$/.test(d.fstype) && !(d.fstype === "crypto_LUKS" && d.children))
                        found.push({
                            path: d.path, disk: disk.path, size: d.size, mounted: d.mountpoint ?? "", locked: d.fstype === "crypto_LUKS",
                            name: d.label || d.partlabel || `${disk.vendor ?? ""} ${disk.model ?? ""}`.trim() || "Drive"
                        });
                    for (const child of d.children ?? [])
                        look(child, disk);
                };
                disks.forEach(d => look(d, d));
                const fresh = found.filter(d => !root.known.includes(d.path));
                root.known = found.map(d => d.path);
                root.list = found;
                if (!root.first)
                    for (const disk of new Set(fresh.map(d => d.disk)))
                        root.greet(fresh.filter(d => d.disk === disk));
                root.first = false;
            }
        }
    }

    /** One that was just plugged in, with all of its parts. */
    function greet(parts): void {
        if (Config.drives.automount)
            parts.filter(d => !d.locked && !d.mounted).forEach(d => mount(d, false));
        // The biggest part that needs no password is what you are after
        const best = [...parts].sort((a, b) => a.locked - b.locked || b.size - a.size)[0];
        if (Config.drives.tell)
            hello.createObject(root, { drive: best });
    }

    Component {
        id: hello

        Process {
            property var drive
            running: true
            command: ["notify-send", "--app-name=Drives", "--icon=drive-removable-media", "--action=default=Open", "--action=open=Open", "--action=eject=Eject", "--", drive.name, SystemStats.fmtBytes(drive.size)]
            stdout: StdioCollector {
                onStreamFinished: {
                    const now = root.list.find(d => d.path === drive.path) ?? drive;
                    if (text.trim() === "eject")
                        root.eject(now);
                    else if (text.trim())
                        root.open(now);
                }
            }
            onExited: destroy()
        }
    }

    // ----- a full disk breaks things in odd ways, so say it early -----

    Timer {
        interval: 3600000
        running: Config.drives.lowSpace > 0 || Config.drives.health
        repeat: true
        onTriggered: {
            if (Config.drives.lowSpace > 0)
                spaceCheck.running = true;
            if (Config.drives.health && Date.now() - root.asked > 864e5) {
                root.asked = Date.now();
                healthCheck.running = true;
            }
        }
    }
    property real warned: 0
    property real asked: 0          // how the disks are, once a day

    Process {
        id: healthCheck
        command: [`${Paths.scripts}/disk-health.sh`]
        stdout: StdioCollector {
            onStreamFinished: {
                for (const line of text.split("\n")) {
                    const [state, model] = line.split("\t");
                    if (state === "failing")
                        Quickshell.execDetached(["notify-send", "--app-name=Drives", "--icon=drive-harddisk", "--urgency=critical", "--", "Your disk may fail soon",
                            `${model} says so itself. Save your files somewhere else today.`]);
                }
            }
        }
    }

    Process {
        id: spaceCheck
        command: ["df", "--output=avail,size,target", "-B1", "/", Paths.home]
        stdout: StdioCollector {
            onStreamFinished: {
                for (const line of text.split("\n").slice(1)) {
                    const f = line.trim().split(/\s+/);
                    const free = parseFloat(f[0]) / 1073741824;
                    if (!(free < Config.drives.lowSpace) || Date.now() - root.warned < 864e5)
                        continue;
                    root.warned = Date.now();
                    Quickshell.execDetached(["notify-send", "--app-name=Drives", "--icon=drive-harddisk", "--urgency=critical", "--", "Your disk is almost full",
                        `${free.toFixed(1)} GiB are left. "aether do cleanUp" shows what takes the space.`]);
                }
            }
        }
    }
}

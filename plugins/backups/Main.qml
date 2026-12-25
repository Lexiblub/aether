import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.utils
import "../../utils/When.js" as When

/** Backs up when it is time, if the disk is there and there is enough power. restic does the work, see backups.sh. */
Scope {
    id: root

    readonly property string place: Plugins.option("backups", "place", "")
    readonly property var folders: Plugins.option("backups", "folders", ["~"])
    readonly property int every: Plugins.option("backups", "every", 24)     // hours, 0 = only when you ask
    readonly property bool far: !/^[\/~]/.test(place)                       // not a folder: over the network

    readonly property var last: memory.value        // { at, changed, bytes, unread, tidied, warned }
    readonly property bool running: worker.running
    readonly property bool opened: window.running
    property real progress: 0
    property string problem: ""

    readonly property string state: running ? `${Math.floor(progress * 100)} %` : !place ? "Choose a place first" : problem || (last.at ? When.describe(last.at) : "None yet")

    StateFile {
        id: memory
        name: "backups"
        value: ({})
    }
    function remember(changes: var): void {
        memory.save(Object.assign({}, memory.value, changes));
    }

    // ----- when -----

    function due(): bool {
        return every > 0 && place !== "" && !running && Date.now() >= (last.at ?? 0) + every * 3600000;
    }

    function consider(): void {
        if (!due())
            return;
        if (Battery.present && !Battery.pluggedIn && Battery.percentage < 40)
            return;
        if (!far)
            start(false);
        else if (Network.connected)
            Network.unlessLimited(() => start(false));
    }

    /** Tells you once that the last one is old, if the disk or the server is never there. */
    function worry(): void {
        const late = Date.now() - (last.at ?? Date.now());
        if (last.warned || late < Math.max(4 * every, 7 * 24) * 3600000)
            return;
        remember({ warned: true });
        Quickshell.execDetached(["notify-send", "--app-name=Backups", "--icon=drive-harddisk", "--", `The last backup is ${Math.floor(late / 86400000)} days old`, far ? "The server did not answer whenever it was time." : "Plug in the disk, and it starts by itself."]);
    }

    Timer {
        // It looks again every quarter of an hour, and when a disk or the power comes
        running: root.every > 0 && root.place !== ""
        interval: 900000
        repeat: true
        onTriggered: root.consider()
    }
    Timer {
        id: soon
        running: true
        interval: 20000
        onTriggered: root.consider()
    }
    Connections {
        target: Drives
        function onListChanged(): void {
            soon.restart();
        }
    }
    Connections {
        target: Battery
        function onPluggedInChanged(): void {
            soon.restart();
        }
    }

    // ----- do it -----

    function start(asked: bool): void {
        if (running)
            return;
        progress = 0;
        problem = "";
        worker.asked = asked;
        worker.tidy = Date.now() - (last.tidied ?? 0) > 7 * 86400000;
        worker.running = true;
    }
    onRunningChanged: Idle.atWork += running ? 1 : -1
    Component.onDestruction: {
        if (running)
            Idle.atWork--;
    }

    Process {
        id: worker
        property bool asked: false          // by you, so say how it went
        property bool tidy: false
        property var sum: null
        command: [Plugins.path("backups", "backups.sh"), "now", root.place, tidy ? "yes" : "no", ...root.folders]
        onStarted: sum = null
        stdout: SplitParser {
            onRead: line => {
                try {
                    const said = JSON.parse(line);
                    if (said.message_type === "status")
                        root.progress = said.percent_done ?? 0;
                    else if (said.message_type === "summary")
                        worker.sum = said;
                } catch (e) {}
            }
        }
        onExited: code => {
            if ((code === 0 || code === 3) && sum) {
                root.remember(Object.assign({ at: Date.now(), changed: sum.files_new + sum.files_changed, bytes: sum.data_added_packed, unread: code === 3, warned: false }, tidy ? { tidied: Date.now() } : {}));
                if (asked)
                    Indicator.say("cloud_done", `Backed up, ${root.last.changed} ${root.last.changed === 1 ? "file was" : "files were"} new`);
                return;
            }
            if (code === 15 || code === 143)
                return;         // you stopped it
            root.problem = ({ 11: "Another backup runs there", 12: "The password is another one", 20: "The disk is not there", 21: "It needs a password", 127: "restic is not installed" })[code] ?? "It did not work";
            // The disk is in a drawer most of the time. That is nothing to tell, but only for a while
            if (!asked && (code === 20 || code === 11 || root.far))
                root.worry();
            else
                Quickshell.execDetached(["notify-send", "--app-name=Backups", "--icon=drive-harddisk", "--", "No backup", root.problem]);
        }
    }

    // ----- look into it -----

    readonly property string mountPoint: `${Paths.runtime}/aether-backups`

    function open(): void {
        if (opened)
            return Apps.openWith(`${mountPoint}/days`);
        window.running = true;
        shown.tries = 0;
        shown.restart();
    }
    function close(): void {
        window.running = false;
    }

    Process {
        id: window
        command: [Plugins.path("backups", "backups.sh"), "open", root.place, root.mountPoint]
        onExited: code => {
            shown.stop();
            if (code !== 0 && code !== 15 && code !== 143)
                Indicator.say("settings_backup_restore", ({ 12: "The password is another one", 20: "The disk is not there", 21: "It needs a password", 22: "It needs the package fuse3", 127: "restic is not installed" })[code] ?? "Could not open the backup");
        }
    }
    Timer {
        // restic needs a moment
        id: shown
        property int tries: 0
        interval: 500
        repeat: true
        onTriggered: {
            if (++tries > 60)
                return stop();
            looker.running = true;
        }
    }
    Process {
        id: looker
        command: ["mountpoint", "-q", root.mountPoint]
        onExited: code => {
            if (code !== 0 || !shown.running)
                return;
            shown.stop();
            Apps.openWith(`${root.mountPoint}/days`);
            Quickshell.execDetached(["notify-send", "--app-name=Backups", "--icon=drive-harddisk", "--", "Your backups are open", "There is one folder for each day. Copy out what you need. To close it, click the tile, or run: aether do backupClose"]);
        }
    }

    // ----- where to find it -----

    readonly property var actions: [
        { id: "backupNow", name: "Back up my files now", desc: `Last time: ${last.at ? When.describe(last.at) : "never"}`, symbol: "settings_backup_restore", words: "restic copy save time machine", run: () => start(true) },
        { id: "backupOpen", name: "Look into the backups", desc: "All copies as folders, to get something back", symbol: "history", words: "restore restic lost deleted file", run: () => open() },
        { id: "backupClose", name: "Close the backups", symbol: "eject", hidden: !opened, run: () => close() }
    ]
    readonly property var tiles: [
        { id: "backups", name: "Backup", icon: () => "settings_backup_restore", sub: () => opened ? "Open. A click closes it" : state, on: () => running || opened,
            run: () => opened ? close() : running ? worker.running = false : place ? start(true) : Visibilities.open("settings", "extensions") }
    ]
}

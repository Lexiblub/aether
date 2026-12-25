pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/** Everything that ends or pauses the session. systemd-logind does the work. */
Singleton {
    id: root

    property bool canHibernate: false
    property bool canFirmware: false        // restart into the settings of the mainboard
    property list<string> systems: []       // other entries of the boot menu, such as "auto-windows"
    property real endsAt: 0                 // a planned shutdown, 0 = none
    property bool updating: false           // pacman is at work. Never turn it off then

    // Your picture, "" = you have none. The number at the end makes the shell load it again when it is another one
    property int faceVersion: 0
    property bool hasFace: false
    readonly property string face: hasFace ? `file://${Paths.home.split("/").map(encodeURIComponent).join("/")}/.face?${faceVersion}` : ""

    function lookForFace(): void {
        faceLooker.running = true;
    }

    Process {
        id: faceLooker
        running: true
        command: ["test", "-s", `${Paths.home}/.face`]
        onExited: code => {
            root.hasFace = code === 0;
            root.faceVersion++;
        }
    }

    function lock(): void {
        Visibilities.locked = true;
    }

    function logOut(): void {
        // "hyprctl dispatch exit" was the default before Hyprland 0.55. It no longer works.
        const own = Config.session.logoutCommand;
        if (own && own !== "hyprctl dispatch exit")
            Quickshell.execDetached(["sh", "-c", own]);
        else
            Hyprland.dispatch("hl.dsp.exit()");
    }

    function suspend(): void {
        Idle.sleep();
    }

    function hibernate(): void {
        if (Config.security.lockBeforeSuspend)
            Visibilities.locked = true;
        after.command = ["systemctl", "hibernate"];
        after.restart();
    }

    function reboot(): void {
        Quickshell.execDetached(["systemctl", "reboot"]);
    }

    function powerOff(): void {
        Quickshell.execDetached(["systemctl", "poweroff"]);
    }

    function firmware(): void {
        Quickshell.execDetached(["systemctl", "reboot", "--firmware-setup"]);
    }

    /** Restarts into another system, once. */
    function rebootTo(entry: string): void {
        Quickshell.execDetached(["systemctl", "reboot", `--boot-loader-entry=${entry}`]);
    }

    /** "auto-windows" as "Windows" */
    function systemName(entry: string): string {
        const name = entry.replace(/^auto-/, "").replace(/\.(conf|efi)$/, "").replace(/[-_]+/g, " ");
        return name.charAt(0).toUpperCase() + name.slice(1);
    }

    /** Shuts down in a while. systemd remembers it, so it also works if Aether is gone by then. */
    function powerOffIn(minutes: int): void {
        plan.command = ["systemctl", "poweroff", `--when=+${minutes}min`];
        plan.running = true;
        plan.at = Date.now() + minutes * 60000;
    }

    function keepRunning(): void {
        plan.command = ["systemctl", "poweroff", "--when=cancel"];
        plan.running = true;
        plan.at = 0;
    }

    // ----- the power button -----

    // systemd would turn the laptop off at once, unless someone asks it not to. The pipe
    // ends this if Aether is gone, so the button always does something.
    Process {
        running: Config.power.button !== "system"
        command: ["systemd-inhibit", "--what=handle-power-key", "--mode=block", "--who=Aether", "--why=Decides what the power button does", "cat"]
        stdinEnabled: true
    }

    function powerButton(): void {
        if (Config.power.button === "menu")
            Visibilities.toggle("session", "");
        else if (Config.power.button === "sleep" && !awake.running) {
            // Timers stand still while the laptop sleeps, so the press that wakes it does not count
            awake.start();
            suspend();
        }
    }

    Timer {
        id: awake
        interval: 5000
    }

    /** What this laptop can do. Only asked for when a menu needs it. */
    function look(): void {
        finder.running = true;
    }

    Timer {
        // The lock screen has to be there before the laptop goes away
        id: after
        property list<string> command
        interval: 700
        onTriggered: Quickshell.execDetached(command)
    }

    Process {
        id: plan
        property real at: 0
        stderr: StdioCollector { id: why }
        onExited: code => {
            root.endsAt = code === 0 ? at : 0;
            if (code !== 0)
                Quickshell.execDetached(["notify-send", "--app-name=Aether", "--icon=system-shutdown", "Could not plan the shutdown", why.text.trim().slice(0, 200)]);
        }
    }

    Process {
        id: finder
        command: ["sh", "-c", `
            ask() { busctl --json=short "$@" 2>/dev/null; }
            m="org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager"
            echo "hibernate $(ask call $m CanHibernate)"
            echo "firmware $(ask call $m CanRebootToFirmwareSetup)"
            echo "entries $(ask get-property $m BootLoaderEntries)"
            echo "planned $(ask get-property $m ScheduledShutdown)"
            [ -e /var/lib/pacman/db.lck ] && echo updating`]
        stdout: StdioCollector {
            onStreamFinished: {
                root.updating = /^updating$/m.test(text);
                for (const line of text.split("\n")) {
                    const cut = line.indexOf(" ");
                    let data;
                    try {
                        data = JSON.parse(line.slice(cut + 1)).data;
                    } catch (e) {
                        continue;
                    }
                    const what = line.slice(0, cut);
                    // "challenge": yes, after you typed your password
                    const yes = ["yes", "challenge"].includes(data?.[0]);
                    if (what === "hibernate")
                        root.canHibernate = yes;
                    else if (what === "firmware")
                        root.canFirmware = yes;
                    else if (what === "entries")
                        root.systems = data.filter(e => /windows|osx|macos|\.conf$|\.efi$/i.test(e) && !/fallback/i.test(e));
                    else if (what === "planned" && data[0] && data[0] !== "") {
                        root.endsAt = data[1] / 1000;
                    }
                }
            }
        }
    }
}

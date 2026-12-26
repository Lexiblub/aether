pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import qs.config

/**
 * Warmer colors in the evening, and a screen that is darker than its darkest setting.
 * hyprsunset does it without any work for the graphics chip, and only runs while it is
 * needed. Without it, Filters does the same.
 */
Singleton {
    id: root

    readonly property string when: Config.nightLight.when       // off | always | sun | times
    readonly property bool scheduled: when === "always" || when !== "off" && Daytime.night(when)
    onScheduledChanged: manual = undefined
    property var manual: undefined          // you switched it by hand. Counts until the plan changes
    readonly property bool on: manual ?? scheduled
    property real dim: 1                    // 1 = as bright as the screen is, 0.2 = very dark

    property bool installed: true           // hyprsunset, and it can run here
    property bool ready: false              // it listens
    readonly property string place: Hyprland.requestSocketPath.replace(/\.socket\.sock$/, ".hyprsunset.sock")
    readonly property bool working: on || level < 6450 || dim < 1

    property bool slow: false               // at sunset nobody should notice
    property real level: on ? Config.nightLight.temperature : 6500
    Behavior on level {
        NumberAnimation { duration: root.slow ? 60000 : 1200 }
    }
    readonly property int kelvin: Math.round(level / 50) * 50
    onKelvinChanged: tell()
    onDimChanged: tell()

    function toggle(): void {
        slow = false;
        manual = !on;
    }

    function setDim(value: real): void {
        dim = Math.max(0.2, Math.min(1, value));
    }

    onWorkingChanged: {
        if (working && installed)
            sunset.running = true;
        else if (!working)
            sunset.running = false;
    }

    Component.onCompleted: {
        if (working)
            sunset.running = true;
        slow = true;
    }

    function tell(): void {
        if (ready && working)
            soon.start();
    }

    Timer {
        // Not more often than anyone can see
        id: soon
        interval: 60
        onTriggered: {
            Hypr.ask(root.place, `temperature ${root.kelvin}`, null);
            Hypr.ask(root.place, `gamma ${Math.round(root.dim * 100)}`, null);
        }
    }

    Process {
        id: sunset
        command: ["sh", "-c", `command -v hyprsunset >/dev/null || exit 127; exec hyprsunset --temperature "$1" --gamma "$2"`, "sh", `${root.kelvin}`, `${Math.round(root.dim * 100)}`]
        onRunningChanged: {
            root.ready = false;
            running ? warmUp.restart() : warmUp.stop();
        }
        onExited: code => {
            if (code === 127)
                root.installed = false;
            else if (root.working)
                other.running = true;
        }
    }

    Timer {
        id: warmUp
        interval: 700
        onTriggered: {
            root.ready = true;
            root.tell();
        }
    }

    Process {
        // It ended at once: either you started one yourself, or it cannot run here
        id: other
        command: ["sh", "-c", 'pgrep -u "$(id -u)" -x hyprsunset >/dev/null && test -S "$1"', "sh", root.place]
        onExited: code => {
            root.installed = code === 0;
            root.ready = code === 0;
            root.tell();
        }
    }
}

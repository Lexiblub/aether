pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/**
 * What happens when nobody is using the laptop: lock, screen off, sleep.
 *
 * If you run a hypridle of your own, it stays in charge and Aether does none
 * of this. Otherwise Aether runs hypridle itself, only to lock the screen
 * before the laptop goes to sleep (closing the lid, for example).
 */
Singleton {
    id: root

    property bool keepAwake: false
    property string owner: ""               // "aether" or "you", "" until checked
    property bool yoursDimsKeyboard: false
    readonly property bool active: owner === "aether"

    readonly property int sleepAfter: Battery.pluggedIn ? Config.power.sleepAfterPluggedIn : Config.power.sleepAfterOnBattery

    function sleep(): void {
        if (Config.security.lockBeforeSuspend)
            Visibilities.locked = true;
        Quickshell.execDetached(["systemctl", "suspend"]);
    }

    readonly property bool screenOff: unused.isIdle || unusedLocked.isIdle
    onScreenOffChanged: Hyprland.dispatch(`hl.dsp.dpms({ action = "${screenOff ? "off" : "on"}" })`)

    IdleTimer {
        active: root.active
        after: Config.power.lockAfter * 60
        onIsIdleChanged: {
            if (isIdle)
                Visibilities.locked = true;
        }
    }

    IdleTimer {
        id: unused
        active: root.active
        after: Config.power.screenOffAfter * 60
    }

    IdleTimer {
        id: unusedLocked
        // The lock screen has little to show, and hides a video that plays
        active: root.active && Visibilities.locked && Config.power.screenOffAfter > 0
        after: 60
        respectInhibitors: false
    }

    IdleTimer {
        id: away
        // Music keeps playing with the screen off
        active: root.active && !Players.isPlaying
        after: root.sleepAfter * 60
        onIsIdleChanged: {
            if (isIdle)
                root.sleep();
        }
    }

    Timer {
        // Woken by accident, and nobody came: back to sleep. This timer stands
        // still while the laptop sleeps.
        interval: away.after * 1000
        running: away.isIdle
        repeat: true
        onTriggered: root.sleep()
    }

    // ----- hypridle: yours or ours -----

    readonly property string sleepConfig: `${Quickshell.shellDir}/hypr/hypridle.conf`

    Timer {
        // Give a hypridle from your own autostart the time to appear
        interval: 4000
        running: true
        onTriggered: check.running = true
    }

    Process {
        id: check
        command: ["sh", "-c", `
            if pgrep -a -x '[.]?hypridle(-wrapped)?' | grep -qvF -- "$1"; then
                echo yours
                grep -qs kbd_backlight "$2" && echo keyboard
            else
                pkill -f -- "hypridle.* -c $1"   # left behind by a shell that crashed
            fi
            true`, "sh", root.sleepConfig, `${Paths.config}/../hypr/hypridle.conf`]
        stdout: StdioCollector {
            onStreamFinished: {
                root.yoursDimsKeyboard = text.includes("keyboard");
                root.owner = text.includes("yours") ? "you" : "aether";
            }
        }
    }

    Process {
        running: root.active && Config.security.lockBeforeSuspend
        command: ["hypridle", "-c", root.sleepConfig]
        // hypridle.conf calls 'aether', which may not be in the session's PATH
        environment: ({ PATH: `${Quickshell.shellDir}/bin:${Quickshell.env("PATH")}` })
    }
}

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
    property int atWork: 0                  // how many things should be finished first, such as a backup
    property string owner: ""               // "aether" or "you", "" until checked
    property bool yoursDimsKeyboard: false
    readonly property bool active: owner === "aether"

    readonly property int sleepAfter: Battery.pluggedIn ? Config.power.sleepAfterPluggedIn : Config.power.sleepAfterOnBattery

    function sleep(): void {
        if (Config.security.lockBeforeSuspend)
            Visibilities.locked = true;
        Quickshell.execDetached(["systemctl", "suspend"]);
    }

    readonly property bool screenOff: unused.isIdle || unusedLocked.isIdle || byHand.isIdle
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

    /** Turns the screen off until somebody touches the laptop again. */
    function darken(): void {
        dark = false;
        dark = true;
    }
    property bool dark: false

    IdleTimer {
        // The key that asked for it is still going up, so wait a second
        id: byHand
        active: root.dark
        after: 1
        respectInhibitors: false
        onIsIdleChanged: {
            if (!isIdle)
                root.dark = false;
        }
    }

    IdleTimer {
        id: away
        // Music keeps playing with the screen off
        active: root.active && !Players.isPlaying && root.atWork === 0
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

    // ----- lock when something with Bluetooth goes away, such as your phone -----

    readonly property var leash: Config.lock.leash ? BluetoothSvc.devices.find(d => d.address === Config.lock.leash) ?? null : null
    readonly property bool near: leash?.connected ?? false
    property bool wasNear: false
    onNearChanged: {
        if (near)
            wasNear = true;
        else if (wasNear)
            gone.restart();
    }

    Timer {
        // It may only have been a short break. If you switched Bluetooth off, that says nothing
        id: gone
        interval: 15000
        onTriggered: {
            if (root.near)
                return;
            root.wasNear = false;
            if (BluetoothSvc.powered && Config.lock.leash)
                Visibilities.locked = true;
        }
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

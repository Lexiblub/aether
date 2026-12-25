pragma Singleton
import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.config
import qs.utils

/** Your own commands for when something happens. They find out more in $AETHER_VALUE. */
Singleton {
    id: root

    readonly property var events: [
        { id: "start", name: "Aether has started" },
        { id: "lock", name: "The screen is locked" },
        { id: "unlock", name: "The screen is unlocked" },
        { id: "plugged", name: "The charger is plugged in" },
        { id: "unplugged", name: "The charger is unplugged" },
        { id: "batteryLow", name: "The battery is low", value: "how much is left, in percent" },
        { id: "online", name: "Connected to a network", value: "the name of the Wi-Fi, or \"cable\"" },
        { id: "offline", name: "No network any more" },
        { id: "bluetooth", name: "A Bluetooth device connects", value: "its name" },
        { id: "screens", name: "A screen comes or goes", value: "the names of all screens" },
        { id: "workspace", name: "Another workspace", value: "its name" },
        { id: "wallpaper", name: "Another wallpaper", value: "the picture" },
        { id: "dark", name: "Dark colors" },
        { id: "light", name: "Light colors" },
        { id: "screenshot", name: "A new screenshot", value: "the picture" },
        { id: "recording", name: "A new recording", value: "the video" },
        { id: "timer", name: "A timer or an alarm rings", value: "its name" },
        { id: "tablet", name: "Folded into a tablet" },
        { id: "laptop", name: "Back to a laptop" },
        { id: "gameOn", name: "Game mode on" },
        { id: "gameOff", name: "Game mode off" },
        { id: "mode", name: "One of your modes starts or ends", value: "its name, nothing at the end" }
    ]

    function fire(event: string, value: string): void {
        for (const hook of Config.hooks.commands)
            if (hook.event === event && hook.command)
                Quickshell.execDetached({ command: ["sh", "-c", hook.command], environment: { AETHER_EVENT: event, AETHER_VALUE: value }, workingDirectory: Paths.home });
    }

    // While Aether starts, everything seems to change. That does not count.
    property bool ready: false

    Timer {
        running: true
        interval: 5000
        onTriggered: {
            root.ready = true;
            root.fire("start", "");
        }
    }

    // Only looks if there is something to do
    LazyLoader {
        active: root.ready && Config.hooks.commands.length > 0

        Scope {
            id: watch

            property bool settled: false        // the first values are no news
            Component.onCompleted: {
                before = devices;
                settled = true;
            }

            function say(event: string, value: string): void {
                if (settled)
                    root.fire(event, value);
            }

            readonly property bool locked: Visibilities.locked
            readonly property bool plugged: Battery.pluggedIn
            readonly property bool dark: Theme.isDark
            readonly property bool tablet: Tablet.on
            readonly property bool game: Modes.game
            readonly property string wallpaper: WallpaperSvc.wanted
            readonly property string workspace: Hyprland.focusedWorkspace?.name ?? ""
            readonly property string screens: [...Quickshell.screens].map(s => s.name).join(" ")
            readonly property string network: !Network.connected ? "" : Network.ssid || "cable"
            readonly property var devices: BluetoothSvc.devices.filter(d => d.connected).map(d => d.name)
            property var before: []

            onLockedChanged: say(locked ? "lock" : "unlock", "")
            onPluggedChanged: say(plugged ? "plugged" : "unplugged", "")
            onDarkChanged: say(dark ? "dark" : "light", "")
            onTabletChanged: say(tablet ? "tablet" : "laptop", "")
            onGameChanged: say(game ? "gameOn" : "gameOff", "")
            onWallpaperChanged: say("wallpaper", wallpaper)
            onWorkspaceChanged: if (workspace) say("workspace", workspace)
            onScreensChanged: say("screens", screens)
            onNetworkChanged: say(network ? "online" : "offline", network)
            onDevicesChanged: {
                for (const name of devices.filter(d => !before.includes(d)))
                    say("bluetooth", name);
                before = devices;
            }
        }
    }
}

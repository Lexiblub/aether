import Quickshell
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

GridLayout {
    id: root

    property string expanded: ""
    signal toggleExpand(string which)

    property bool gameMode: false

    columns: 2
    columnSpacing: Appearance.padding.small
    rowSpacing: Appearance.padding.small

    ToggleTile {
        Layout.fillWidth: true
        readonly property bool cable: Network.ethernet && !Network.ssid
        icon: cable ? "lan" : Icons.wifi(Network.strength, Network.connected)
        label: Network.ssid || (cable ? "Ethernet" : "Wi-Fi")
        sublabel: Network.connected ? "Connected" : Network.wifiEnabled ? "On" : "Off"
        checked: Network.wifiEnabled
        expandable: true
        onToggled: Network.toggleWifi()
        onExpandClicked: {
            Network.scan();
            root.toggleExpand("wifi");
        }
    }

    ToggleTile {
        Layout.fillWidth: true
        icon: BluetoothSvc.connectedCount > 0 ? "bluetooth_connected" : "bluetooth"
        label: "Bluetooth"
        sublabel: BluetoothSvc.powered
            ? (BluetoothSvc.connectedCount > 0 ? `${BluetoothSvc.connectedCount} connected` : "On")
            : "Off"
        checked: BluetoothSvc.powered
        expandable: true
        onToggled: BluetoothSvc.togglePower()
        onExpandClicked: root.toggleExpand("bluetooth")
    }

    ToggleTile {
        Layout.fillWidth: true
        icon: Notifs.dnd ? "notifications_off" : "notifications"
        label: "Do not disturb"
        sublabel: Notifs.dnd ? "On" : "Off"
        checked: Notifs.dnd
        onToggled: Notifs.toggleDnd()
    }

    ToggleTile {
        Layout.fillWidth: true
        icon: "coffee"
        label: "Keep awake"
        sublabel: Idle.keepAwake ? "Until you turn it off" : "Off"
        checked: Idle.keepAwake
        onToggled: Idle.keepAwake = !Idle.keepAwake
    }

    ToggleTile {
        Layout.fillWidth: true
        visible: ScreenRotation.available
        icon: Icons.rotation(ScreenRotation.orientation, ScreenRotation.auto)
        label: "Auto-rotate"
        sublabel: ScreenRotation.auto ? "On" : "Locked"
        checked: ScreenRotation.auto
        onToggled: ScreenRotation.toggleAuto()
    }

    ToggleTile {
        Layout.fillWidth: true
        Layout.columnSpan: ScreenRotation.available ? 1 : 2
        icon: "sports_esports"
        label: "Game mode"
        sublabel: root.gameMode ? "Animations off" : "Off"
        checked: root.gameMode
        onToggled: {
            if (root.gameMode) {
                Quickshell.execDetached(["hyprctl", "reload"]); // back to what your config says
                return;
            }
            root.gameMode = true;
            Quickshell.execDetached(["hyprctl", "eval",
                "hl.config({ animations = { enabled = false }, decoration = { blur = { enabled = false }, shadow = { enabled = false } } })"]);
        }
    }

    Connections {
        target: Hyprland

        function onRawEvent(event): void {
            if (event.name === "configreloaded")
                root.gameMode = false;
        }
    }
}

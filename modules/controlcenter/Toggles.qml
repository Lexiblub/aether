import Quickshell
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
        icon: Network.ethernet ? "lan" : Icons.wifi(Network.strength, Network.connected)
        label: Network.ssid || (Network.ethernet ? "Ethernet" : "Wi-Fi")
        sublabel: Network.wifiEnabled ? (Network.connected ? "Connected" : "On") : "Off"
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
        icon: "sports_esports"
        label: "Game mode"
        sublabel: root.gameMode ? "Animations off" : "Off"
        checked: root.gameMode
        onToggled: {
            root.gameMode = !root.gameMode;
            const v = root.gameMode ? 0 : 1;
            Quickshell.execDetached(["hyprctl", "--batch",
                `keyword animations:enabled ${v}; keyword decoration:blur:enabled ${v}; keyword decoration:shadow:enabled ${v}`]);
        }
    }
}

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

StyledRect {
    id: root

    property bool vertical: true

    implicitWidth: grid.implicitWidth + Appearance.padding.small * 2
    implicitHeight: grid.implicitHeight + Appearance.padding.small * 2
    radius: Appearance.rounding.full
    color: Theme.alpha(Theme.surfaceContainerHigh, 0.6)

    GridLayout {
        id: grid
        anchors.centerIn: parent
        columns: root.vertical ? 1 : -1
        rows: root.vertical ? -1 : 1
        columnSpacing: Appearance.padding.small
        rowSpacing: Appearance.padding.small

        MaterialIcon {
            Layout.alignment: Qt.AlignCenter
            text: Network.ethernet ? "lan" : Icons.wifi(Network.strength, Network.connected)
            color: Network.connected ? Theme.onSurfaceVariant : Theme.error
            font.pixelSize: Appearance.font.large
        }

        MaterialIcon {
            Layout.alignment: Qt.AlignCenter
            visible: BluetoothSvc.powered
            text: BluetoothSvc.connectedCount > 0 ? "bluetooth_connected" : "bluetooth"
            color: Theme.onSurfaceVariant
            font.pixelSize: Appearance.font.large
        }

        MaterialIcon {
            Layout.alignment: Qt.AlignCenter
            text: Icons.volume(Audio.volume, Audio.muted)
            color: Audio.muted ? Theme.error : Theme.onSurfaceVariant
            font.pixelSize: Appearance.font.large
        }

        MaterialIcon {
            Layout.alignment: Qt.AlignCenter
            visible: Audio.micMuted
            text: "mic_off"
            color: Theme.error
            font.pixelSize: Appearance.font.large
        }

        MaterialIcon {
            Layout.alignment: Qt.AlignCenter
            visible: Config.bar.showBattery && Battery.present
            text: Icons.battery(Battery.percentage, Battery.charging)
            color: Battery.low ? Theme.error : Theme.onSurfaceVariant
            font.pixelSize: Appearance.font.large
        }

        StyledText {
            Layout.alignment: Qt.AlignCenter
            visible: Config.bar.showBattery && Battery.present && !root.vertical
            text: `${Math.round(Battery.percentage * 100)}%`
            font.pixelSize: Appearance.font.small
            color: Battery.low ? Theme.error : Theme.onSurfaceVariant
        }
    }

    StateLayer {
        onClicked: Visibilities.toggle("controlcenter", "")
    }
}

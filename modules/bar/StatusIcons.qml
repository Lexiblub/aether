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
            color: Network.connected ? Theme.overSurfaceVariant : Theme.error
            font.pixelSize: Appearance.font.large
        }

        MaterialIcon {
            Layout.alignment: Qt.AlignCenter
            visible: BluetoothSvc.powered
            text: BluetoothSvc.connectedCount > 0 ? "bluetooth_connected" : "bluetooth"
            color: Theme.overSurfaceVariant
            font.pixelSize: Appearance.font.large
        }

        MaterialIcon {
            Layout.alignment: Qt.AlignCenter
            text: Icons.volume(Audio.volume, Audio.muted)
            color: Audio.muted ? Theme.error : Theme.overSurfaceVariant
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
            visible: Idle.keepAwake
            text: "coffee"
            color: Theme.overSurfaceVariant
            font.pixelSize: Appearance.font.large
        }

        GridLayout {
            Layout.alignment: Qt.AlignCenter
            visible: Config.bar.showBattery && Battery.present
            columns: root.vertical ? 1 : -1
            rows: root.vertical ? -1 : 1
            columnSpacing: 2
            rowSpacing: 0

            readonly property color color: Battery.low ? Theme.error
                : Battery.charging ? Theme.primary : Theme.overSurfaceVariant

            MaterialIcon {
                Layout.alignment: Qt.AlignCenter
                text: Icons.battery(Battery.percentage, Battery.charging)
                color: parent.color
                font.pixelSize: Appearance.font.large
            }

            StyledText {
                Layout.alignment: Qt.AlignCenter
                // The bar is narrow: no room for a % sign below the icon
                text: root.vertical ? Battery.percent : `${Battery.percent}%`
                font.pixelSize: Appearance.font.small
                font.weight: 600
                color: parent.color
            }
        }
    }

    StateLayer {
        onClicked: Visibilities.toggle("controlcenter", "")
    }
}

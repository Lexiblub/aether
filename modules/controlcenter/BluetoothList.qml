import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

StyledRect {
    implicitHeight: col.implicitHeight + Appearance.padding.large * 2
    radius: Appearance.rounding.large
    color: Theme.surfaceContainerLow

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: Appearance.padding.large
        spacing: Appearance.padding.small

        StyledText {
            text: "Paired devices"
            font.pixelSize: Appearance.font.small
            color: Theme.overSurfaceVariant
        }

        Repeater {
            model: BluetoothSvc.paired

            StyledRect {
                id: devRow

                required property var modelData

                Layout.fillWidth: true
                implicitHeight: 40
                radius: Appearance.rounding.normal
                color: devRow.modelData.connected ? Theme.primaryContainer : "transparent"

                StateLayer {
                    onClicked: BluetoothSvc.toggleDevice(devRow.modelData)
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Appearance.padding.normal
                    anchors.rightMargin: Appearance.padding.normal
                    spacing: Appearance.padding.normal

                    MaterialIcon {
                        text: "bluetooth"
                        font.pixelSize: Appearance.font.large
                        color: devRow.modelData.connected ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: devRow.modelData.name || devRow.modelData.address
                        color: devRow.modelData.connected ? Theme.overPrimaryContainer : Theme.overSurface
                    }
                    StyledText {
                        visible: devRow.modelData.batteryAvailable ?? false
                        text: `${Math.round((devRow.modelData.battery ?? 0) * 100)}%`
                        font.pixelSize: Appearance.font.small
                        color: devRow.modelData.connected ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
                    }
                }
            }
        }

        StyledText {
            visible: BluetoothSvc.paired.length === 0
            text: BluetoothSvc.powered ? "No paired devices — pair via bluetoothctl or your settings" : "Bluetooth is off"
            color: Theme.overSurfaceVariant
            font.pixelSize: Appearance.font.small
        }
    }
}

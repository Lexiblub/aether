import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

StyledRect {
    implicitHeight: col.implicitHeight + Appearance.padding.large * 2
    radius: Appearance.rounding.large
    color: Theme.raised(Theme.surfaceContainerLow)

    Component.onCompleted: Drives.refresh()

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: Appearance.padding.large
        spacing: Appearance.padding.small

        Repeater {
            model: Drives.list

            RowLayout {
                id: drive
                required property var modelData
                Layout.fillWidth: true
                spacing: Appearance.padding.normal

                MaterialIcon {
                    text: drive.modelData.locked ? "lock" : "hard_drive"
                    color: drive.modelData.mounted ? Theme.primary : Theme.overSurfaceVariant
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    StyledText {
                        Layout.fillWidth: true
                        text: drive.modelData.name
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: `${SystemStats.fmtBytes(drive.modelData.size)}${drive.modelData.mounted ? `  ·  ${drive.modelData.mounted}` : ""}`
                        elide: Text.ElideMiddle
                        font.pixelSize: Appearance.font.small
                        color: Theme.overSurfaceVariant
                    }
                }
                TextButton {
                    implicitHeight: 30
                    text: drive.modelData.locked ? "Unlock" : "Open"
                    onClicked: {
                        Drives.open(drive.modelData);
                        Visibilities.close("controlcenter");
                    }
                }
                IconButton {
                    icon: "eject"
                    iconSize: Appearance.font.large
                    onClicked: Drives.eject(drive.modelData)
                    Hint {
                        text: "Make it safe to unplug"
                    }
                }
            }
        }

        StyledText {
            visible: Drives.list.length === 0
            text: "No USB stick or disk"
            color: Theme.overSurfaceVariant
            font.pixelSize: Appearance.font.small
        }
    }
}

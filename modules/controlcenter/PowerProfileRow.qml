import Quickshell.Services.UPower
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

RowLayout {
    id: root

    visible: PowerProfiles.hasPerformanceProfile || PowerProfiles.profile !== PowerProfile.Balanced
    spacing: Appearance.padding.small

    readonly property var profiles: [
        { p: PowerProfile.PowerSaver, icon: "energy_savings_leaf", label: "Saver" },
        { p: PowerProfile.Balanced, icon: "balance", label: "Balanced" },
        { p: PowerProfile.Performance, icon: "rocket_launch", label: "Performance" }
    ]

    Repeater {
        model: root.profiles

        StyledRect {
            id: tile

            required property var modelData
            readonly property bool active: PowerProfiles.profile === modelData.p

            Layout.fillWidth: true
            implicitHeight: 44
            radius: Appearance.rounding.normal
            color: active ? Theme.secondaryContainer : Theme.surfaceContainerHigh

            StateLayer {
                onClicked: PowerProfiles.profile = tile.modelData.p
            }

            RowLayout {
                anchors.centerIn: parent
                spacing: Appearance.padding.small

                MaterialIcon {
                    text: tile.modelData.icon
                    font.pixelSize: Appearance.font.large
                    color: tile.active ? Theme.onSecondaryContainer : Theme.onSurfaceVariant
                }
                StyledText {
                    text: tile.modelData.label
                    font.pixelSize: Appearance.font.small
                    color: tile.active ? Theme.onSecondaryContainer : Theme.onSurfaceVariant
                }
            }
        }
    }
}

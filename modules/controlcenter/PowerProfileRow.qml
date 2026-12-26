import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

RowLayout {
    id: root

    spacing: Appearance.padding.small

    readonly property var profiles: [
        { name: "power-saver", icon: "energy_savings_leaf", label: "Saver" },
        { name: "balanced", icon: "balance", label: "Balanced" },
        { name: "performance", icon: "rocket_launch", label: "Performance" }
    ]

    Repeater {
        model: root.profiles.filter(p => Power.profiles.includes(p.name))

        StyledRect {
            id: tile

            required property var modelData
            readonly property bool active: Power.profile === modelData.name

            Layout.fillWidth: true
            implicitHeight: 44
            radius: Appearance.rounding.normal
            color: active ? Theme.secondaryContainer : Theme.raised(Theme.surfaceContainerHigh)

            StateLayer {
                onClicked: Power.select(tile.modelData.name)
            }

            RowLayout {
                anchors.centerIn: parent
                spacing: Appearance.padding.small

                MaterialIcon {
                    text: tile.modelData.icon
                    font.pixelSize: Appearance.font.large
                    color: tile.active ? Theme.overSecondaryContainer : Theme.overSurfaceVariant
                }
                StyledText {
                    text: tile.modelData.label
                    font.pixelSize: Appearance.font.small
                    color: tile.active ? Theme.overSecondaryContainer : Theme.overSurfaceVariant
                }
            }
        }
    }
}

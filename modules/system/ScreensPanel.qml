import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** What a projector or a second screen shows. */
Panel {
    id: win

    name: "screens"
    implicitWidth: 620

    readonly property var modes: [
        { id: "laptop", icon: "laptop_chromebook", label: "Laptop only" },
        { id: "mirror", icon: "content_copy", label: "The same on both" },
        { id: "extend", icon: "splitscreen_right", label: "Side by side" },
        { id: "second", icon: "tv", label: "Second only" }
    ]
    property int selected: modes.findIndex(m => m.id === Screens.mode)

    Component.onCompleted: Screens.refresh()

    function choose(index: int): void {
        Screens.show(modes[index].id);
        Visibilities.close("screens");
    }

    ColumnLayout {
        width: parent.width
        spacing: Appearance.padding.large

        RowLayout {
            Layout.fillWidth: true
            spacing: Appearance.padding.normal
            focus: true
            Keys.onLeftPressed: win.selected = Math.max(0, win.selected - 1)
            Keys.onRightPressed: win.selected = Math.min(3, win.selected + 1)
            Keys.onTabPressed: win.selected = (win.selected + 1) % 4
            Keys.onReturnPressed: win.choose(win.selected)

            Repeater {
                model: win.modes

                StyledRect {
                    id: tile
                    required property var modelData
                    required property int index
                    readonly property bool active: Screens.mode === modelData.id

                    Layout.fillWidth: true
                    implicitHeight: 120
                    opacity: Screens.others.length || modelData.id === "laptop" ? 1 : 0.4
                    color: active ? Theme.primaryContainer : Theme.raised(Theme.surfaceContainerHigh)
                    border.width: win.selected === index ? 2 : 0
                    border.color: Theme.primary

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: parent.width - Appearance.padding.normal * 2
                        spacing: Appearance.padding.small

                        MaterialIcon {
                            Layout.alignment: Qt.AlignHCenter
                            text: tile.modelData.icon
                            font.pixelSize: Appearance.font.huge
                            color: tile.active ? Theme.overPrimaryContainer : Theme.overSurface
                        }
                        StyledText {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: tile.modelData.label
                            wrapMode: Text.Wrap
                            font.pixelSize: Appearance.font.small
                            color: tile.active ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
                        }
                    }
                    StateLayer {
                        onClicked: win.choose(tile.index)
                    }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            StyledText {
                Layout.fillWidth: true
                text: Screens.others.length ? Screens.others.map(o => o.model || o.description || o.name).join(", ") : "No other screen is connected"
                color: Theme.overSurfaceVariant
                font.pixelSize: Appearance.font.small
            }
            TextButton {
                kind: "plain"
                icon: "settings"
                text: "Resolution and position"
                onClicked: Visibilities.open("settings", "displays")
            }
        }
    }
}

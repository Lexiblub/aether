import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

Panel {
    id: win
    required property var main

    name: "containers"
    implicitWidth: 520

    ColumnLayout {
        width: parent.width
        spacing: Appearance.padding.normal

        StyledText {
            Layout.fillWidth: true
            text: "Containers and virtual machines"
            font.pixelSize: Appearance.font.large
            font.weight: 600
        }
        StyledText {
            Layout.fillWidth: true
            visible: text !== ""
            wrapMode: Text.Wrap
            text: win.main.refused ? "Docker is there, but you may not use it. Add yourself to its group, then log in again: sudo usermod -aG docker $USER"
                : win.main.list.length ? "" : "There are none. This shows what Docker, Podman, Distrobox and libvirt have."
            color: Theme.overSurfaceVariant
            font.pixelSize: Appearance.font.small
        }
        ListView {
            id: view
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, 440)
            clip: true
            spacing: 2
            model: Rows {
                of: win.main.list
            }

            delegate: Item {
                id: row
                required property int index
                readonly property var one: win.main.list[index] ?? ({ kind: "", name: "", image: "", status: "" })
                readonly property bool busy: win.main.working === one.id

                width: view.width
                implicitHeight: 52

                StateLayer {
                    radius: Appearance.rounding.small
                    onClicked: menu.open(row, win.main.choices(row.one).map(c => Object.assign({ line: false }, c)))
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Appearance.padding.normal
                    anchors.rightMargin: Appearance.padding.small
                    spacing: Appearance.padding.normal

                    MaterialIcon {
                        text: win.main.symbol(row.one)
                        color: row.one.on ? Theme.primary : Theme.outline
                        fill: row.one.on ? 1 : 0
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        StyledText {
                            Layout.fillWidth: true
                            text: row.one.name
                            elide: Text.ElideRight
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: row.busy ? "One moment…" : win.main.about(row.one)
                            elide: Text.ElideRight
                            color: Theme.overSurfaceVariant
                            font.pixelSize: Appearance.font.small
                        }
                    }
                    IconButton {
                        enabled: !row.busy
                        icon: row.one.on ? "stop" : "play_arrow"
                        onClicked: win.main.run(row.one.on ? "stop" : "start", row.one)
                        Hint { text: row.one.on ? "Stop" : "Start" }
                    }
                }
            }
        }
        StyledText {
            Layout.fillWidth: true
            visible: win.main.problem !== ""
            wrapMode: Text.Wrap
            text: win.main.problem
            color: Theme.error
            font.pixelSize: Appearance.font.small
        }
    }

    ContextMenu {
        id: menu
    }
}

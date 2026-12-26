import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets
import "../../utils/When.js" as When

Panel {
    id: win
    required property var main

    name: "github"
    implicitWidth: 520

    ColumnLayout {
        width: parent.width
        spacing: Appearance.padding.normal

        RowLayout {
            Layout.fillWidth: true
            spacing: 0
            StyledText {
                Layout.fillWidth: true
                text: win.main.list.length ? `${win.main.list.length} unread` : win.main.problem ? win.main.server : "Nothing new"
                font.pixelSize: Appearance.font.large
                font.weight: 600
            }
            IconButton {
                visible: win.main.list.length > 0
                icon: "done_all"
                onClicked: win.main.markRead("all")
                Hint { text: "Mark all as read" }
            }
            IconButton {
                enabled: !win.main.looking
                icon: win.main.looking ? "hourglass_top" : "refresh"
                onClicked: win.main.look()
                Hint { text: "Look for new ones" }
            }
            IconButton {
                icon: "open_in_new"
                onClicked: Apps.openWith(`https://${win.main.server}/notifications`)
                Hint { text: `Open ${win.main.server}` }
            }
        }
        ListView {
            id: view
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, 480)
            visible: count > 0
            clip: true
            spacing: 2
            model: Rows {
                of: win.main.list
            }

            delegate: Item {
                id: row
                required property int index
                readonly property var one: win.main.list[index] ?? ({ id: "", title: "", repo: "", kind: "", why: "", at: 0 })

                width: view.width
                implicitHeight: 52

                StateLayer {
                    radius: Appearance.rounding.small
                    onClicked: {
                        win.main.open(row.one);
                        Visibilities.close("github");
                    }
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Appearance.padding.normal
                    anchors.rightMargin: Appearance.padding.small
                    spacing: Appearance.padding.normal

                    MaterialIcon {
                        text: win.main.symbol(row.one)
                        color: Theme.primary
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        StyledText {
                            Layout.fillWidth: true
                            text: row.one.title
                            elide: Text.ElideRight
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: `${win.main.about(row.one)}  ·  ${When.ago(row.one.at)}`
                            elide: Text.ElideRight
                            font.pixelSize: Appearance.font.small
                            color: Theme.overSurfaceVariant
                        }
                    }
                    IconButton {
                        icon: "done"
                        onClicked: win.main.markRead(row.one.id)
                        Hint { text: "Mark as read" }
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
        TextButton {
            visible: win.main.keyless
            icon: "key"
            text: "Give it a key"
            onClicked: Plugins.settings("github")
        }
    }
}

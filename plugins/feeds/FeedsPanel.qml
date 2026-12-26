import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets
import "../../utils/When.js" as When

Panel {
    id: win
    required property var main
    property string only: ""            // the address of one feed

    readonly property var items: only ? main.items.filter(i => i.address === only) : main.items

    name: "feeds"
    implicitWidth: 560
    onOnlyChanged: view.positionViewAtBeginning()

    ColumnLayout {
        width: parent.width
        spacing: Appearance.padding.normal

        RowLayout {
            Layout.fillWidth: true
            spacing: 0
            StyledText {
                Layout.fillWidth: true
                text: "News"
                font.pixelSize: Appearance.font.large
                font.weight: 600
            }
            IconButton {
                visible: win.main.unread.length > 0
                icon: "done_all"
                onClicked: win.main.mark(win.items.map(i => i.link), true)
                Hint { text: win.only ? "Mark these as read" : "Mark all as read" }
            }
            IconButton {
                enabled: !win.main.loading
                icon: win.main.loading ? "hourglass_top" : "refresh"
                onClicked: win.main.load()
                Hint { text: "Look for new ones" }
            }
            IconButton {
                icon: "settings"
                onClicked: Plugins.settings("feeds")
                Hint { text: "Choose the feeds" }
            }
        }
        Flow {
            Layout.fillWidth: true
            visible: win.main.feeds.length > 1
            spacing: Appearance.padding.small
            Repeater {
                model: [{ address: "", name: "All" }, ...win.main.feeds.filter(f => f.items.length).map(f => ({ address: f.address, name: win.main.nameOf(f) }))]
                TextButton {
                    required property var modelData
                    kind: win.only === modelData.address ? "filled" : "tonal"
                    text: modelData.name
                    onClicked: win.only = modelData.address
                }
            }
        }
        ListView {
            id: view
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, 520)
            visible: count > 0
            clip: true
            spacing: 2
            model: Rows {
                of: win.items
            }

            delegate: Item {
                id: row
                required property int index
                readonly property var item: win.items[index] ?? ({ title: "", feed: "", link: "", at: 0, text: "" })
                readonly property bool read: win.main.readOnes.has(item.link)

                width: view.width
                implicitHeight: texts.implicitHeight + Appearance.padding.normal * 2

                StateLayer {
                    radius: Appearance.rounding.small
                    buttons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: {
                        win.main.open(row.item);
                        Visibilities.close("feeds");
                    }
                    onMiddleClicked: win.main.open(row.item)
                    onRightClicked: menu.open(row, [
                        { name: "Open it, and stay here", symbol: "open_in_new", run: () => win.main.open(row.item) },
                        { name: row.read ? "Mark as unread" : "Mark as read", symbol: "done", run: () => win.main.mark([row.item.link], !row.read) },
                        { name: "Copy the link", symbol: "content_copy", run: () => Apps.copy(row.item.link) }
                    ])
                }
                Rectangle {
                    x: Appearance.padding.small
                    y: Appearance.padding.normal + 6
                    width: 6
                    height: 6
                    radius: 3
                    visible: !row.read
                    color: Theme.primary
                }
                ColumnLayout {
                    id: texts
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: Appearance.padding.large + 4
                    anchors.rightMargin: Appearance.padding.normal
                    y: Appearance.padding.normal
                    spacing: 2

                    StyledText {
                        Layout.fillWidth: true
                        text: row.item.title
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        font.weight: row.read ? 400 : 600
                        color: row.read ? Theme.overSurfaceVariant : Theme.overSurface
                    }
                    StyledText {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: row.item.text
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        font.pixelSize: Appearance.font.small
                        color: Theme.overSurfaceVariant
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: row.item.feed + (row.item.at ? `  ·  ${When.ago(row.item.at)}` : "")
                        elide: Text.ElideRight
                        font.pixelSize: Appearance.font.small
                        color: Theme.outline
                    }
                }
            }
        }
        StyledText {
            Layout.fillWidth: true
            visible: text !== ""
            wrapMode: Text.Wrap
            text: win.main.problems.map(f => `${win.main.nameOf(f)}: ${f.problem}`).join("\n")
            color: Theme.error
            font.pixelSize: Appearance.font.small
        }
        TextButton {
            visible: !win.main.addresses.length
            icon: "add"
            text: "Add pages"
            onClicked: Plugins.settings("feeds")
        }
    }

    ContextMenu {
        id: menu
    }
}

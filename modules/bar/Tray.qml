import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.config

GridLayout {
    id: root

    property bool vertical: true

    columns: vertical ? 1 : -1
    rows: vertical ? -1 : 1
    columnSpacing: Appearance.padding.small
    rowSpacing: Appearance.padding.small

    Repeater {
        model: SystemTray.items

        Item {
            id: item

            required property SystemTrayItem modelData

            Layout.alignment: Qt.AlignCenter
            implicitWidth: Appearance.font.larger
            implicitHeight: Appearance.font.larger

            IconImage {
                anchors.fill: parent
                source: item.modelData.icon
                asynchronous: true
            }

            QsMenuAnchor {
                id: menuAnchor
                menu: item.modelData.menu
                anchor.window: item.QsWindow.window
                anchor.rect.x: item.QsWindow.contentItem ? item.mapToItem(item.QsWindow.contentItem, 0, item.height).x : 0
                anchor.rect.y: item.QsWindow.contentItem ? item.mapToItem(item.QsWindow.contentItem, 0, item.height).y : 0
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: event => {
                    if (event.button === Qt.LeftButton)
                        item.modelData.activate();
                    else if (item.modelData.hasMenu)
                        menuAnchor.open();
                }
            }
        }
    }
}

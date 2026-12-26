import Quickshell.Wayland
import QtQuick

/** What is in a window right now. The icon of its app stands in until there is a picture. */
Item {
    id: root

    property var handle: null       // as in Windows.clients
    property string icon: ""
    property bool live: false       // keep the picture up to date. Costs battery

    ScreencopyView {
        id: view
        anchors.centerIn: parent
        constraintSize: Qt.size(root.width, root.height)
        captureSource: root.visible ? root.handle?.wayland ?? null : null
        live: root.live
    }

    AppIcon {
        anchors.centerIn: parent
        visible: !view.hasContent
        name: root.icon
        size: Math.max(16, Math.min(48, Math.min(root.width, root.height) * 0.6))
    }
}

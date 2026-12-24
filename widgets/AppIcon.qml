import Quickshell.Widgets
import QtQuick
import qs.config
import qs.utils

/** An app's icon. A plain symbol stands in when the icon theme does not have it. */
Item {
    id: root

    property string name: ""            // icon name, path or URL
    property real size: Appearance.font.larger
    property alias symbol: symbol.text

    implicitWidth: size
    implicitHeight: size

    IconImage {
        id: image
        anchors.fill: parent
        source: Icons.app(root.name)
        asynchronous: true
    }

    MaterialIcon {
        id: symbol
        anchors.centerIn: parent
        visible: image.source.toString() === "" || image.status === Image.Error
        text: "select_window_2"
        font.pixelSize: root.size
        color: Theme.overSurfaceVariant
    }
}

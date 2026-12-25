import Quickshell.Widgets
import QtQuick
import qs.config
import qs.utils

/** An app's icon. A plain symbol stands in when the icon theme does not have it. */
Item {
    id: root

    property string name: ""            // icon name, path or URL
    property real size: Appearance.font.larger
    property string symbol: "select_window_2"

    implicitWidth: size
    implicitHeight: size

    IconImage {
        id: image
        anchors.fill: parent
        source: Icons.app(root.name)
        asynchronous: true
    }

    Loader {
        anchors.centerIn: parent
        active: image.source.toString() === "" || image.status === Image.Error
        sourceComponent: MaterialIcon {
            text: root.symbol
            font.pixelSize: Math.round(root.size)
            color: Theme.overSurfaceVariant
        }
    }
}

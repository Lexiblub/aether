import Quickshell.Widgets
import QtQuick
import qs.config
import qs.utils
import qs.widgets

/** A picture in a frame. */
Item {
    id: root
    property var entry: ({})
    readonly property bool there: picture.status === Image.Ready

    implicitWidth: 280
    implicitHeight: there ? 280 * picture.implicitHeight / picture.implicitWidth : 180

    ClippingRectangle {
        anchors.fill: parent
        radius: Appearance.rounding.normal
        color: Theme.surfaceContainer

        Image {
            id: picture
            anchors.fill: parent
            source: root.entry.path ? `file://${Paths.expandHome(root.entry.path).split("/").map(encodeURIComponent).join("/")}` : ""
            sourceSize.width: 280 * Math.max(1, root.entry.size ?? 1) * 2
            asynchronous: true
            fillMode: Image.PreserveAspectFit
        }
        StyledText {
            anchors.centerIn: parent
            visible: !root.there
            text: root.entry.path ? "Not a picture" : "Choose a picture"
            color: Theme.overSurfaceVariant
        }
    }
}

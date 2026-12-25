import Quickshell.Widgets
import QtQuick
import qs.services

/** Your picture, ~/.face. Not there if you have none. */
ClippingRectangle {
    id: root

    property int size: 88

    visible: picture.status === Image.Ready
    implicitWidth: size
    implicitHeight: size
    radius: size / 2
    color: "transparent"

    Image {
        id: picture
        anchors.fill: parent
        source: Session.face
        sourceSize: Qt.size(root.size * 2, root.size * 2)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
    }
}

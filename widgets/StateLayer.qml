import QtQuick
import qs.config

/**
 * Material-style interaction layer: hover/press tint + click signal.
 * Drop into any rounded rect; fills the parent.
 */
Rectangle {
    id: root

    property color layerColor: Theme.overSurface
    property alias cursorShape: mouse.cursorShape
    property alias enabled: mouse.enabled
    property alias buttons: mouse.acceptedButtons

    signal clicked()
    signal rightClicked()
    signal middleClicked()

    anchors.fill: parent
    radius: parent?.radius ?? 0
    color: mouse.pressed ? Theme.alpha(layerColor, 0.14)
         : mouse.containsMouse ? Theme.alpha(layerColor, 0.08)
         : "transparent"

    Behavior on color {
        ColorAnimation {
            duration: Appearance.anim.fast
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: event => event.button === Qt.RightButton ? root.rightClicked() : event.button === Qt.MiddleButton ? root.middleClicked() : root.clicked()
    }
}

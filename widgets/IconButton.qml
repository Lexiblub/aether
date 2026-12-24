import QtQuick
import qs.config

StyledRect {
    id: root

    property alias icon: iconText.text
    property alias iconColor: iconText.color
    property alias fill: iconText.fill
    property alias iconSize: iconText.font.pixelSize
    property bool active: false
    property color activeColor: Theme.primaryContainer

    signal clicked()

    implicitWidth: implicitHeight
    implicitHeight: iconText.font.pixelSize + Appearance.padding.normal * 2
    radius: Appearance.rounding.full
    color: active ? activeColor : "transparent"

    MaterialIcon {
        id: iconText
        anchors.centerIn: parent
        color: root.active ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
        fill: root.active ? 1 : 0
    }

    StateLayer {
        layerColor: root.active ? Theme.overPrimaryContainer : Theme.overSurface
        onClicked: root.clicked()
    }
}

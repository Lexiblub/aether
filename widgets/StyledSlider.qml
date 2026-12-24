import QtQuick
import QtQuick.Controls
import qs.config

Slider {
    id: root

    property alias icon: iconLabel.text

    implicitHeight: 36

    background: Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: root.availableWidth
        height: root.implicitHeight
        radius: Appearance.rounding.full
        color: Theme.surfaceContainerHighest

        Rectangle {
            width: root.visualPosition * parent.width
            height: parent.height
            radius: parent.radius
            color: Theme.primary

            Behavior on width {
                enabled: !root.pressed
                NumberAnimation { duration: Appearance.anim.fast }
            }
        }

        MaterialIcon {
            id: iconLabel
            anchors.left: parent.left
            anchors.leftMargin: Appearance.padding.normal
            anchors.verticalCenter: parent.verticalCenter
            font.pixelSize: Appearance.font.large
            color: root.visualPosition > 0.12 ? Theme.overPrimary : Theme.overSurfaceVariant
        }
    }

    handle: Rectangle {
        x: root.leftPadding + root.visualPosition * (root.availableWidth - width)
        anchors.verticalCenter: parent.verticalCenter
        width: 4
        height: root.implicitHeight - 8
        radius: 2
        color: Theme.overSurface
        visible: root.pressed || root.hovered
    }
}

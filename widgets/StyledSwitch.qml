import QtQuick
import QtQuick.Controls
import qs.config

Switch {
    id: root

    implicitWidth: 52
    implicitHeight: 30

    indicator: Rectangle {
        anchors.fill: parent
        radius: Appearance.rounding.full
        color: root.checked ? Theme.primary : Theme.surfaceContainerHighest
        border.width: root.checked ? 0 : 2
        border.color: Theme.outline

        Behavior on color {
            ColorAnimation { duration: Appearance.anim.fast }
        }

        Rectangle {
            x: root.checked ? parent.width - width - 4 : 6
            anchors.verticalCenter: parent.verticalCenter
            width: root.checked ? 22 : 14
            height: width
            radius: Appearance.rounding.full
            color: root.checked ? Theme.overPrimary : Theme.outline

            Behavior on x {
                NumberAnimation {
                    duration: Appearance.anim.fast
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.standard
                }
            }
            Behavior on width {
                NumberAnimation { duration: Appearance.anim.fast }
            }
        }
    }
}

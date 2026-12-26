import QtQuick
import QtQuick.Controls
import qs.config

Switch {
    id: root

    property bool on: false     // how it really is. 'checked' is ahead of it for a moment after a click

    checked: on
    onClicked: settle.restart()

    Timer {
        // It may not have worked, for example because you closed the question for the password.
        // While something is still at work on it, the switch is off limits
        id: settle
        interval: 1500
        onTriggered: {
            if (root.enabled)
                root.checked = Qt.binding(() => root.on);
            else
                restart();
        }
    }

    implicitWidth: 52
    implicitHeight: 30

    indicator: Rectangle {
        anchors.fill: parent
        radius: Appearance.rounding.full
        color: root.checked ? Theme.primary : Theme.raised(Theme.surfaceContainerHighest)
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

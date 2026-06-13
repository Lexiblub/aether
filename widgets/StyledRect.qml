import QtQuick
import qs.config

Rectangle {
    color: "transparent"
    radius: Appearance.rounding.normal

    Behavior on color {
        ColorAnimation {
            duration: Appearance.anim.fast
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standard
        }
    }
}

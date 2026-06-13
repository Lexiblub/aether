import QtQuick
import qs.config

Text {
    id: root

    property real fill: 0
    property int grade: Theme.isDark ? -25 : 0

    color: Theme.onSurface
    font.family: Appearance.font.material
    font.pixelSize: Appearance.font.larger
    font.variableAxes: ({
        FILL: root.fill,
        GRAD: root.grade,
        opsz: Math.max(20, font.pixelSize),
        wght: 400
    })
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter

    Behavior on fill {
        NumberAnimation {
            duration: Appearance.anim.fast
        }
    }

    Behavior on color {
        ColorAnimation {
            duration: Appearance.anim.fast
        }
    }
}

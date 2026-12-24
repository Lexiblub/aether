import QtQuick
import qs.config

Text {
    id: root

    property real fill: 0
    property int grade: Theme.isDark ? -25 : 0
    // Goes through its own property because reading font.pixelSize inside
    // font.variableAxes makes the font depend on itself (binding loop).
    readonly property real opticalSize: Math.max(20, Math.min(48, font.pixelSize))

    // Qt's own way of drawing text leaves holes in filled symbols
    renderType: Text.NativeRendering
    color: Theme.overSurface
    font.family: Appearance.font.material
    font.pixelSize: Appearance.font.larger
    font.variableAxes: ({
        FILL: root.fill,
        GRAD: root.grade,
        opsz: root.opticalSize,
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

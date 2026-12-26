import QtQuick
import qs.config

Text {
    id: root

    property real fill: 0
    property int grade: Theme.isDark ? -25 : 0
    // Symbols are drawn differently for each size. This is no binding, because the font would
    // depend on itself then.
    property real opticalSize: 24
    onFontChanged: newFont => opticalSize = Math.max(20, Math.min(48, newFont.pixelSize))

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

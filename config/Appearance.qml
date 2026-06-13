pragma Singleton
import Quickshell
import QtQuick

/**
 * Derived design tokens: spacing, rounding, fonts, animation curves.
 * Everything scales from Config so the settings app sliders affect the
 * whole shell instantly.
 */
Singleton {
    id: root

    readonly property real scale: Config.appearance.spacing

    readonly property QtObject padding: QtObject {
        readonly property real small: 6 * scale
        readonly property real normal: 10 * scale
        readonly property real large: 16 * scale
        readonly property real larger: 24 * scale
    }

    readonly property QtObject rounding: QtObject {
        readonly property real small: 8 * Config.appearance.rounding
        readonly property real normal: 14 * Config.appearance.rounding
        readonly property real large: 22 * Config.appearance.rounding
        readonly property real full: 500
    }

    readonly property QtObject font: QtObject {
        readonly property string family: Config.appearance.fontFamily
        readonly property string mono: Config.appearance.monoFontFamily
        readonly property string material: "Material Symbols Rounded"
        readonly property real small: 11 * Config.appearance.fontScale
        readonly property real normal: 13 * Config.appearance.fontScale
        readonly property real large: 16 * Config.appearance.fontScale
        readonly property real larger: 20 * Config.appearance.fontScale
        readonly property real huge: 32 * Config.appearance.fontScale
    }

    readonly property QtObject anim: QtObject {
        readonly property real speed: Config.appearance.animationSpeed
        readonly property int fast: speed > 0 ? 150 / speed : 0
        readonly property int normal: speed > 0 ? 300 / speed : 0
        readonly property int slow: speed > 0 ? 500 / speed : 0
        // Material 3 emphasized / standard easing as BezierSpline control points
        readonly property list<real> emphasized: [0.05, 0, 2 / 15, 0.06, 1 / 6, 0.4, 5 / 24, 0.82, 0.25, 1, 1, 1]
        readonly property list<real> standard: [0.3, 0, 0, 1, 1, 1]
        readonly property list<real> standardDecel: [0, 0, 0, 1, 1, 1]
    }
}

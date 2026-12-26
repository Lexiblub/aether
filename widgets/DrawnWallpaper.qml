import QtQuick
import QtQuick.Shapes
import qs.config

/**
 * A wallpaper that Aether draws itself, in the colors of the theme. It needs next to no
 * memory, and fits every screen.
 */
Item {
    id: root

    property string kind: "hills"       // see WallpaperSvc.drawings

    function mix(a: color, b: color, much: real): color {
        return Qt.rgba(a.r + (b.r - a.r) * much, a.g + (b.g - a.g) * much, a.b + (b.b - a.b) * much, 1);
    }

    // The area below a line that goes up and down. All numbers are parts of the width and height
    function below(level: real, size: real, bends: real, start: real): string {
        const w = width, h = height, step = 1 / 12;
        const y = x => level + size * (Math.sin(x * bends + start) + 0.4 * Math.sin(x * bends * 2.3 + start * 1.7));
        const slope = x => size * bends * (Math.cos(x * bends + start) + 0.92 * Math.cos(x * bends * 2.3 + start * 1.7));
        let path = `M 0 ${h} L 0 ${y(0) * h}`;
        for (let i = 0; i < 12; i++) {
            const a = i * step, b = a + step;
            path += ` C ${(a + step / 3) * w} ${(y(a) + slope(a) * step / 3) * h} ${(b - step / 3) * w} ${(y(b) - slope(b) * step / 3) * h} ${b * w} ${y(b) * h}`;
        }
        return `${path} L ${w} ${h} Z`;
    }

    component Layer: Shape {
        property alias path: line.path
        property color color
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillColor: color
            PathSvg {
                id: line
            }
        }
    }
    component Circle: Rectangle {
        property real size: 0.4         // of the longer side
        property real middleX
        property real middleY
        width: Math.max(root.width, root.height) * size
        height: width
        radius: width / 2
        x: root.width * middleX - width / 2
        y: root.height * middleY - height / 2
    }

    clip: true

    Loader {
        anchors.fill: parent
        active: root.width > 0 && root.height > 0
        sourceComponent: ({ hills, waves, circles, glow, plain })[root.kind] ?? hills
    }

    Component {
        id: hills
        Rectangle {
            gradient: Gradient {
                GradientStop { position: 0; color: root.mix(Theme.surface, Theme.primary, Theme.isDark ? 0.16 : 0.30) }
                GradientStop { position: 0.6; color: root.mix(Theme.surface, Theme.tertiary, Theme.isDark ? 0.34 : 0.22) }
            }
            Circle {
                size: 0.11
                middleX: 0.72
                middleY: 0.30
                color: root.mix(Theme.tertiary, Theme.isDark ? "white" : Theme.surface, 0.45)
            }
            Repeater {
                model: [
                    { level: 0.60, size: 0.050, bends: 6.0, start: 0.6, much: 0.42 },
                    { level: 0.69, size: 0.060, bends: 5.0, start: 2.6, much: 0.28 },
                    { level: 0.80, size: 0.050, bends: 6.5, start: 4.4, much: 0.16 },
                    { level: 0.91, size: 0.035, bends: 4.5, start: 0.2, much: 0.07 }
                ]
                Layer {
                    required property var modelData
                    path: root.below(modelData.level, modelData.size, modelData.bends, modelData.start)
                    color: Theme.isDark ? root.mix(Theme.surface, Theme.primary, modelData.much) : root.mix(Theme.primary, Theme.surface, 0.22 + modelData.much * 1.3)
                }
            }
        }
    }

    Component {
        id: waves
        Rectangle {
            color: Theme.surface
            Repeater {
                model: [
                    { level: 0.34, size: 0.09, start: 0.4, color: Theme.primary, much: 0.10 },
                    { level: 0.47, size: 0.08, start: 1.3, color: Theme.primary, much: 0.18 },
                    { level: 0.60, size: 0.08, start: 2.2, color: Theme.secondary, much: 0.26 },
                    { level: 0.73, size: 0.07, start: 3.1, color: Theme.tertiary, much: 0.36 },
                    { level: 0.87, size: 0.06, start: 4.0, color: Theme.tertiary, much: 0.50 }
                ]
                Layer {
                    required property var modelData
                    path: root.below(modelData.level, modelData.size, 4.2, modelData.start)
                    color: root.mix(Theme.surface, modelData.color, modelData.much)
                }
            }
        }
    }

    Component {
        id: circles
        Rectangle {
            color: root.mix(Theme.surface, Theme.primary, 0.05)
            Circle { size: 0.62; middleX: 0.88; middleY: 0.12; color: root.mix(Theme.surface, Theme.primary, 0.16) }
            Circle { size: 0.40; middleX: 0.88; middleY: 0.12; color: root.mix(Theme.surface, Theme.primary, 0.30) }
            Circle { size: 0.20; middleX: 0.88; middleY: 0.12; color: root.mix(Theme.surface, Theme.primary, 0.55) }
            Circle { size: 0.50; middleX: 0.10; middleY: 0.98; color: root.mix(Theme.surface, Theme.tertiary, 0.18) }
            Circle { size: 0.28; middleX: 0.10; middleY: 0.98; color: root.mix(Theme.surface, Theme.tertiary, 0.36) }
            Circle { size: 0.07; middleX: 0.56; middleY: 0.66; color: root.mix(Theme.surface, Theme.secondary, 0.45) }
        }
    }

    Component {
        id: glow
        Rectangle {
            color: Theme.surface

            component Light: Shape {
                id: light
                property color color
                property real middleX
                property real middleY
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: -1
                    fillGradient: RadialGradient {
                        centerX: root.width * light.middleX
                        centerY: root.height * light.middleY
                        focalX: centerX
                        focalY: centerY
                        centerRadius: Math.max(root.width, root.height) * 0.62
                        GradientStop { position: 0; color: Theme.alpha(light.color, Theme.isDark ? 0.42 : 0.5) }
                        GradientStop { position: 1; color: Theme.alpha(light.color, 0) }
                    }
                    PathSvg {
                        path: `M 0 0 H ${root.width} V ${root.height} H 0 Z`
                    }
                }
            }
            Light { middleX: 0.12; middleY: 0.08; color: Theme.primary }
            Light { middleX: 0.95; middleY: 0.90; color: Theme.tertiary }
        }
    }

    Component {
        id: plain
        Rectangle {
            color: Theme.surface
        }
    }
}

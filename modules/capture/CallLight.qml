import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Shapes
import qs.config
import qs.services

/** A bright frame around the screen that lights up your face in a video call. Clicks go through it. */
Scope {
    id: root

    property real before: -1        // how bright the screen was

    // A lamp of that many kelvin
    readonly property color color: {
        const t = Config.capture.lightWarmth / 100, part = v => Math.max(0, Math.min(1, v / 255));
        return Qt.rgba(1, part(99.47 * Math.log(t) - 161.12), part(138.52 * Math.log(t - 10) - 305.04), 1);
    }

    Component.onCompleted: {
        if (!Brightness.available)
            return;
        before = Brightness.value;
        Brightness.set(1);
    }
    Component.onDestruction: {
        // Unless you changed it meanwhile
        if (before >= 0 && Brightness.value > 0.98)
            Brightness.set(before);
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "aether-light"
            WlrLayershell.layer: WlrLayer.Overlay
            mask: Region {}
            anchors {
                left: true
                right: true
                top: true
                bottom: true
            }

            // Bright at the edge, then it fades. Drawn once, it costs nothing while it is on
            readonly property real solid: Config.capture.lightWidth * 0.4
            readonly property real soft: Config.capture.lightWidth * 0.9
            readonly property list<real> steps: [0, 0.12, 0.42, 0.8, 1]

            component Fade: Gradient {
                property bool back: false
                GradientStop { position: 0; color: Qt.alpha(root.color, win.steps[back ? 4 : 0]) }
                GradientStop { position: 0.25; color: Qt.alpha(root.color, win.steps[back ? 3 : 1]) }
                GradientStop { position: 0.5; color: Qt.alpha(root.color, win.steps[2]) }
                GradientStop { position: 0.75; color: Qt.alpha(root.color, win.steps[back ? 1 : 3]) }
                GradientStop { position: 1; color: Qt.alpha(root.color, win.steps[back ? 0 : 4]) }
            }

            Rectangle {
                anchors.fill: parent
                color: "transparent"
                border.width: win.solid
                border.color: root.color
            }
            Repeater {
                // Top, bottom, left, right
                model: 4

                Rectangle {
                    required property int index
                    readonly property bool upright: index < 2
                    readonly property bool first: index % 2 === 0
                    x: upright ? win.solid + win.soft : first ? win.solid : win.width - win.solid - win.soft
                    y: !upright ? win.solid + win.soft : first ? win.solid : win.height - win.solid - win.soft
                    width: upright ? win.width - x * 2 : win.soft
                    height: upright ? win.soft : win.height - y * 2
                    gradient: Fade {
                        back: first
                        orientation: upright ? Gradient.Vertical : Gradient.Horizontal
                    }
                }
            }
            Repeater {
                // The corners between them
                model: 4

                Shape {
                    id: corner
                    required property int index
                    readonly property bool far: index % 2 === 1
                    readonly property bool low: index > 1
                    x: far ? win.width - win.solid - win.soft : win.solid
                    y: low ? win.height - win.solid - win.soft : win.solid
                    width: win.soft
                    height: win.soft
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        strokeWidth: -1
                        fillGradient: RadialGradient {
                            centerX: corner.far ? 0 : win.soft
                            centerY: corner.low ? 0 : win.soft
                            centerRadius: win.soft
                            focalX: centerX
                            focalY: centerY
                            GradientStop { position: 0; color: Qt.alpha(root.color, win.steps[0]) }
                            GradientStop { position: 0.25; color: Qt.alpha(root.color, win.steps[1]) }
                            GradientStop { position: 0.5; color: Qt.alpha(root.color, win.steps[2]) }
                            GradientStop { position: 0.75; color: Qt.alpha(root.color, win.steps[3]) }
                            GradientStop { position: 1; color: Qt.alpha(root.color, win.steps[4]) }
                        }
                        PathRectangle {
                            width: win.soft
                            height: win.soft
                        }
                    }
                }
            }
        }
    }
}

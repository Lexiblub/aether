import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Shapes
import qs.config

/** Makes the corners of the screen round. Four tiny windows, and none if it is off. */
Variants {
    model: {
        const list = [];
        if (Config.appearance.screenCorners > 0)
            for (const screen of Quickshell.screens)
                for (const turn of [0, 90, 180, 270])
                    list.push({ screen, turn });
        return list;
    }

    PanelWindow {
        id: corner

        required property var modelData
        readonly property int turn: modelData.turn
        readonly property int size: Config.appearance.screenCorners

        screen: modelData.screen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "aether-corners"
        WlrLayershell.layer: WlrLayer.Overlay
        implicitWidth: size
        implicitHeight: size
        mask: Region {}                 // clicks go through
        anchors {
            top: turn === 0 || turn === 90
            bottom: turn === 180 || turn === 270
            left: turn === 0 || turn === 270
            right: turn === 90 || turn === 180
        }

        Shape {
            id: shape
            readonly property int size: parent.width
            anchors.fill: parent
            rotation: corner.turn
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: -1
                fillColor: "black"
                PathLine { x: shape.size; y: 0 }
                PathArc { x: 0; y: shape.size; radiusX: shape.size; radiusY: shape.size; direction: PathArc.Counterclockwise }
                PathLine { x: 0; y: 0 }
            }
        }
    }
}

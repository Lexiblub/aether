import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.config
import qs.services

/** With a finger, swipe in from an edge of the screen. Only in tablet mode, unless you want it always. */
Variants {
    model: {
        const list = [];
        if (Tablet.touch)
            for (const screen of Quickshell.screens)
                for (const [edge, action] of Object.entries({ left: Config.touch.fromLeft, right: Config.touch.fromRight, top: Config.touch.fromTop, bottom: Config.touch.fromBottom }))
                    if (action)
                        list.push({ screen, edge, action });
        return list;
    }

    PanelWindow {
        id: win

        required property var modelData
        readonly property string edge: modelData.edge
        readonly property bool upright: edge === "left" || edge === "right"

        screen: modelData.screen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "aether-edge"
        WlrLayershell.layer: WlrLayer.Overlay
        implicitWidth: 14
        implicitHeight: 14
        anchors {
            left: edge !== "right"
            right: edge !== "left"
            top: edge !== "bottom"
            bottom: edge !== "top"
        }

        MultiPointTouchArea {
            property bool ready: true
            anchors.fill: parent
            mouseEnabled: false
            onPressed: ready = true
            onUpdated: points => {
                const p = points[0], dx = p.x - p.startX, dy = p.y - p.startY;
                const way = ({ left: dx, right: -dx, top: dy, bottom: -dy })[win.edge];
                if (!ready || way < 36 || way < Math.abs(win.upright ? dy : dx))
                    return;
                ready = false;      // once for each swipe
                Actions.run(win.modelData.action, "");
            }
        }
    }
}

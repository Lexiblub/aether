import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.services

Scope {
    id: root

    property bool shown: false
    readonly property string shape: Plugins.option("crosshair", "shape", "cross")
    readonly property int size: Plugins.option("crosshair", "size", 18)
    readonly property color color: Plugins.option("crosshair", "color", "") || "#39ff6a"

    readonly property list<var> actions: [
        { id: "crosshair", name: "Crosshair", desc: "A mark in the middle of the screen, on or off", symbol: "point_scan", words: "game aim cross", run: () => shown = !shown }
    ]
    readonly property list<var> tiles: [
        { id: "crosshair", name: "Crosshair", icon: () => "point_scan", sub: () => shown ? "On" : "Off", on: () => shown, run: () => shown = !shown }
    ]

    LazyLoader {
        active: root.shown

        PanelWindow {
            screen: Windows.screen
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "aether-corners"
            WlrLayershell.layer: WlrLayer.Overlay
            mask: Region {}             // clicks go to the game
            implicitWidth: root.size + 4
            implicitHeight: root.size + 4

            // Without a dark line around it, it would disappear on a bright wall
            component Stroke: Rectangle {
                anchors.centerIn: parent
                color: root.color
                border.width: 1
                border.color: "#a0000000"
            }

            Stroke {
                visible: root.shape === "cross"
                width: root.size
                height: 4
            }
            Stroke {
                visible: root.shape === "cross"
                width: 4
                height: root.size
            }
            Stroke {
                visible: root.shape !== "cross"
                width: root.shape === "dot" ? Math.max(5, root.size / 3) : root.size
                height: width
                radius: width / 2
                color: root.shape === "dot" ? root.color : "transparent"
                border.width: root.shape === "dot" ? 1 : 2
                border.color: root.shape === "dot" ? "#a0000000" : root.color
            }
        }
    }
}

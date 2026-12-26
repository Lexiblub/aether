import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.config
import qs.services

/** Rings that close in on the pointer, for the moments when you cannot find it. */
PanelWindow {
    id: win

    readonly property var spot: Indicator.spot
    readonly property var on: [...Quickshell.screens].find(s => spot && spot.x >= s.x && spot.x < s.x + s.width && spot.y >= s.y && spot.y < s.y + s.height) ?? null

    screen: on ?? Windows.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "aether-corners"
    WlrLayershell.layer: WlrLayer.Overlay
    mask: Region {}
    anchors {
        left: true
        right: true
        top: true
        bottom: true
    }

    Repeater {
        model: 3

        Rectangle {
            id: ring
            required property int index
            property real near: 0

            x: (win.spot?.x ?? 0) - (win.on?.x ?? 0) - width / 2
            y: (win.spot?.y ?? 0) - (win.on?.y ?? 0) - height / 2
            width: 44 + (1 - near) * 420
            height: width
            radius: width / 2
            color: "transparent"
            border.width: 5
            border.color: Theme.primary
            opacity: near < 0.05 ? 0 : 0.9

            SequentialAnimation on near {
                PauseAnimation { duration: ring.index * 140 }
                NumberAnimation { from: 0; to: 1; duration: 520; easing.type: Easing.OutCubic }
            }
        }
    }
}

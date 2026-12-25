import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs.config
import qs.services

/** Four thin lines around the part of the screen that is recorded, or taken as a long picture. */
Scope {
    id: root

    readonly property var part: ((Capture.longPart || Recorder.region).match(/-?\d+/g) ?? [0, 0, 0, 0]).map(n => parseInt(n))
    readonly property var monitor: Hyprland.monitors.values.find(m => part[0] >= m.x && part[1] >= m.y && part[0] < m.x + m.width / m.scale && part[1] < m.y + m.height / m.scale) ?? null
    readonly property real x: part[0] - (monitor?.x ?? 0)
    readonly property real y: part[1] - (monitor?.y ?? 0)

    Variants {
        model: ["top", "bottom", "left", "right"]

        PanelWindow {
            required property string modelData
            readonly property bool flat: modelData === "top" || modelData === "bottom"

            screen: [...Quickshell.screens].find(s => s.name === root.monitor?.name) ?? Quickshell.screens[0]
            color: Theme.error
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "aether-region"
            WlrLayershell.layer: WlrLayer.Overlay
            mask: Region {}
            anchors.left: true
            anchors.top: true
            margins.left: root.x + (modelData === "right" ? root.part[2] + 1 : -3)
            margins.top: root.y + (modelData === "bottom" ? root.part[3] + 1 : -3)
            implicitWidth: flat ? root.part[2] + 6 : 2
            implicitHeight: flat ? 2 : root.part[3] + 6
        }
    }
}

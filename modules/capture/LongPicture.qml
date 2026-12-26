import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** Says what to do while a long picture is taken, and ends it. Stands beside that part of the screen. */
PanelWindow {
    id: win

    readonly property var part: (Capture.longPart.match(/-?\d+/g) ?? [0, 0, 0, 0]).map(n => parseInt(n))
    readonly property var monitor: Hyprland.monitors.values.find(m => part[0] >= m.x && part[1] >= m.y && part[0] < m.x + m.width / m.scale && part[1] < m.y + m.height / m.scale) ?? null
    readonly property var spot: {
        const x = part[0] - (monitor?.x ?? 0), y = part[1] - (monitor?.y ?? 0), w = part[2], h = part[3], gap = 10;
        const wide = screen?.width ?? 0, high = screen?.height ?? 0;
        const middle = Math.max(4, Math.min(wide - implicitWidth - 4, x + (w - implicitWidth) / 2));
        if (y + h + gap + implicitHeight <= high)
            return [middle, y + h + gap];
        if (y - gap - implicitHeight >= 0)
            return [middle, y - gap - implicitHeight];
        if (x + w + gap + implicitWidth <= wide)
            return [x + w + gap, y + 40];
        if (x - gap - implicitWidth >= 0)
            return [x - gap - implicitWidth, y + 40];
        return [middle, high - implicitHeight - 4];
    }

    screen: [...Quickshell.screens].find(s => s.name === monitor?.name) ?? Quickshell.screens[0]
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "aether-region"
    WlrLayershell.layer: WlrLayer.Overlay
    anchors.left: true
    anchors.top: true
    margins.left: Math.round(spot[0])
    margins.top: Math.round(spot[1])
    implicitWidth: row.implicitWidth + Appearance.padding.normal * 2
    implicitHeight: 46

    StyledRect {
        anchors.fill: parent
        radius: Appearance.rounding.full
        color: Theme.surfaceContainer
        border.width: 1
        border.color: Capture.longLost ? Theme.error : Theme.outlineVariant

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: Appearance.padding.small

            MaterialIcon {
                Layout.leftMargin: Appearance.padding.small
                text: Capture.longLost ? "arrow_upward" : "swipe_vertical"
                color: Capture.longLost ? Theme.error : Theme.primary
            }
            StyledText {
                Layout.preferredWidth: 210
                text: Capture.longLost ? "Too far at once. Scroll back a little" : `Scroll down slowly  ·  ${Capture.longHigh} pixels`
                font.pixelSize: Appearance.font.small
            }
            TextButton {
                kind: "filled"
                icon: "check"
                text: "Done"
                onClicked: Capture.endLong(true)
            }
            IconButton {
                icon: "close"
                iconSize: Appearance.font.large
                onClicked: Capture.endLong(false)
            }
        }
    }
}

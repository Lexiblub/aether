import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs.config
import qs.services

/**
 * A panel of the shell: a rounded card in a window of its own. Closes with Escape, and
 * with a click elsewhere. Anchor it to an edge, or not at all to have it in the middle.
 */
PanelWindow {
    id: win

    required property string name       // as in Visibilities.open(name)
    property alias card: card
    property int padding: Appearance.padding.large
    default property alias content: inner.data

    // Next to the bar, beside what it was opened from
    property bool nextToBar: false
    readonly property string side: Config.bar.position
    readonly property bool upright: side === "left" || side === "right"
    readonly property real room: (screen?.height ?? 800) - ScreenKeyboard.height
    readonly property real offset: {
        const room = upright ? win.room : screen?.width ?? 0;
        const size = upright ? implicitHeight : implicitWidth;
        const gap = Appearance.padding.normal;
        const at = Visibilities.along < 0 ? room : Visibilities.along - size / 2;
        return Math.max(gap, Math.min(room - size - gap, at));
    }

    anchors.left: nextToBar && side !== "right"
    anchors.right: nextToBar && side === "right"
    anchors.top: nextToBar && side !== "bottom"
    anchors.bottom: nextToBar && side === "bottom"
    margins.left: !nextToBar ? 0 : upright ? Appearance.padding.normal : offset
    margins.right: !nextToBar ? 0 : Appearance.padding.normal
    margins.top: !nextToBar ? 0 : upright ? offset : Appearance.padding.normal
    margins.bottom: !nextToBar ? 0 : Appearance.padding.normal

    visible: Visibilities.current === name
    color: "transparent"
    WlrLayershell.namespace: `aether-${name}`
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Normal
    implicitWidth: 480
    implicitHeight: Math.min(inner.childrenRect.height + padding * 2, win.room * 0.9)

    HyprlandFocusGrab {
        windows: [win, ...ScreenKeyboard.windows]
        active: win.visible && Visibilities.clicksClose
        onCleared: Visibilities.close(win.name)
    }

    /** What Escape does. A panel that can go back a step has its own. */
    function leave(): void {
        Visibilities.close(name);
    }

    Shortcut {
        sequence: "Escape"
        onActivated: win.leave()
    }

    StyledRect {
        id: card
        anchors.fill: parent
        color: Theme.panel(Theme.surface)
        radius: Appearance.rounding.large
        border.width: 1
        border.color: Theme.outlineVariant

        Item {
            id: inner
            anchors.fill: parent
            anchors.margins: win.padding
        }
    }
}

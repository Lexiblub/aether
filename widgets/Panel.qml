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

    visible: Visibilities.current === name
    color: "transparent"
    WlrLayershell.namespace: `aether-${name}`
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Normal
    implicitWidth: 480
    implicitHeight: Math.min(inner.childrenRect.height + padding * 2, (screen?.height ?? 800) * 0.9)

    HyprlandFocusGrab {
        windows: [win]
        active: win.visible
        onCleared: Visibilities.close(win.name)
    }

    Shortcut {
        sequence: "Escape"
        onActivated: Visibilities.close(win.name)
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

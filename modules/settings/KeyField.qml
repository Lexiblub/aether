import Quickshell.Wayland
import QtQuick
import qs.config
import qs.utils
import qs.widgets

/** Click it, press the keys, and it knows what Hyprland calls them. */
StyledRect {
    id: root

    property string keys: ""            // "SUPER + SHIFT + S"
    property bool recording: false
    property string held: ""

    signal chosen(string keys)

    implicitWidth: Math.max(160, label.implicitWidth + Appearance.padding.large * 2)
    implicitHeight: 36
    radius: Appearance.rounding.small
    color: Theme.surfaceContainerHigh
    border.width: recording ? 2 : 1
    border.color: recording ? Theme.primary : Theme.outlineVariant

    function start(): void {
        recording = true;
        held = "";
        forceActiveFocus();
    }
    onActiveFocusChanged: {
        if (!activeFocus)
            recording = false;
    }

    StyledText {
        id: label
        anchors.centerIn: parent
        text: root.recording ? root.held || "Press the keys" : root.keys ? KeyNames.prettyKeys(root.keys) : "Choose keys"
        color: root.recording || !root.keys ? Theme.overSurfaceVariant : Theme.overSurface
    }
    StateLayer {
        onClicked: root.start()
    }

    ShortcutInhibitor {
        // Otherwise Hyprland would run what the keys do now, and they never arrive here
        window: root.Window.window
        enabled: root.recording
    }

    readonly property var special: ({
        [Qt.Key_Return]: "Return", [Qt.Key_Enter]: "KP_Enter", [Qt.Key_Space]: "Space", [Qt.Key_Tab]: "Tab", [Qt.Key_Backtab]: "Tab", [Qt.Key_Escape]: "Escape",
        [Qt.Key_Left]: "left", [Qt.Key_Right]: "right", [Qt.Key_Up]: "up", [Qt.Key_Down]: "down", [Qt.Key_Home]: "Home", [Qt.Key_End]: "End",
        [Qt.Key_PageUp]: "Prior", [Qt.Key_PageDown]: "Next", [Qt.Key_Insert]: "Insert", [Qt.Key_Delete]: "Delete", [Qt.Key_Backspace]: "BackSpace",
        [Qt.Key_Print]: "Print", [Qt.Key_Pause]: "Pause", [Qt.Key_Menu]: "Menu"
    })

    Keys.onPressed: event => {
        if (!recording)
            return;
        event.accepted = true;
        const mods = [[Qt.MetaModifier, "SUPER"], [Qt.ControlModifier, "CTRL"], [Qt.AltModifier, "ALT"], [Qt.ShiftModifier, "SHIFT"]].filter(m => event.modifiers & m[0]).map(m => m[1]);
        const own = { [Qt.Key_Meta]: "SUPER", [Qt.Key_Super_L]: "SUPER", [Qt.Key_Super_R]: "SUPER", [Qt.Key_Control]: "CTRL", [Qt.Key_Alt]: "ALT", [Qt.Key_Shift]: "SHIFT" }[event.key];
        if (own) {
            held = [...new Set([...mods, own])].map(m => m[0] + m.slice(1).toLowerCase()).join(" + ") + " + …";
            return;
        }
        if (event.key === Qt.Key_Escape && !mods.length) {
            recording = false;
            return;
        }
        let key = special[event.key] ?? "";
        if (!key && event.key >= Qt.Key_F1 && event.key <= Qt.Key_F24)
            key = `F${event.key - Qt.Key_F1 + 1}`;
        if (!key && event.key >= Qt.Key_A && event.key <= Qt.Key_Z)
            key = String.fromCharCode(event.key);
        // Everything else by its place on the keyboard, so that Shift and the layout do not matter
        if (!key)
            key = `code:${event.nativeScanCode}`;
        // A plain letter would never reach an app again
        if (!mods.length && /^[A-Z]$|^(Space|Return|Tab|BackSpace|Delete|left|right|up|down)$|^code:/.test(key) && !/^XF86/.test(key)) {
            held = "Add Super, Ctrl or Alt";
            return;
        }
        recording = false;
        root.chosen([...mods, key].join(" + "));
    }
    Keys.onReleased: event => {
        if (recording)
            held = "";
        event.accepted = recording;
    }
}

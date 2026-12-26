import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.config
import qs.services
import qs.widgets

/** The keyboard at the bottom of the screen. It never takes the focus from what you type in. */
PanelWindow {
    id: win

    readonly property real scale: Config.screenKeyboard.size

    // As wide as the place next to the bar, but only the keys can be touched
    anchors {
        left: true
        right: true
        bottom: true
    }
    mask: Region { item: card }
    margins.bottom: Appearance.padding.small
    color: "transparent"
    exclusionMode: Config.screenKeyboard.push ? ExclusionMode.Normal : ExclusionMode.Ignore
    exclusiveZone: Config.screenKeyboard.push ? implicitHeight + margins.bottom : 0
    WlrLayershell.namespace: "aether-keyboard"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    implicitWidth: (screen?.width ?? 1200) - (["left", "right"].includes(Config.bar.position) ? Config.bar.size : 0)     // what it will be
    implicitHeight: keys.implicitHeight + 34

    Component.onCompleted: ScreenKeyboard.windows = [win]
    Component.onDestruction: {
        ScreenKeyboard.windows = [];
        ScreenKeyboard.height = 0;
    }

    Binding {
        target: ScreenKeyboard
        property: "height"
        value: Config.screenKeyboard.push ? win.implicitHeight + win.margins.bottom : 0
    }

    StyledRect {
        id: card
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(win.width - 16, 1040 * win.scale)
        height: parent.height
        color: Theme.panel(Theme.surface)
        radius: Appearance.rounding.large
        border.width: 1
        border.color: Theme.outlineVariant

        // Pull it down, or touch it, to put it away
        Item {
            id: handle
            width: parent.width
            height: 22
            Rectangle {
                anchors.centerIn: parent
                width: 60
                height: 5
                radius: 3
                color: Theme.outline
            }
            DragHandler {
                target: null
                onTranslationChanged: {
                    if (activeTranslation.y > 50)
                        ScreenKeyboard.open = false;
                }
            }
            TapHandler {
                onTapped: ScreenKeyboard.open = false
            }
        }

        ScreenKeys {
            id: keys
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: handle.bottom
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            keyHeight: Math.round(Math.max(38, Math.min(64, card.width / 20)))

            onTyped: (value, code, mods) => ScreenKeyboard.type(value, code, mods)
            onPressed: (name, code, mods) => name === "Super" ? Actions.run("launcher", "") : ScreenKeyboard.press(code, mods)
            onHide: ScreenKeyboard.open = false
        }
    }
}

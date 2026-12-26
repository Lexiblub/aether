import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/**
 * Steers the pointer with the keys. The screen is a map of the keyboard: a key takes the
 * pointer to where it is on the map, and the next one does the same within that part.
 */
PanelWindow {
    id: win

    // The parts chosen so far, each within the one before. In units of this screen
    property var parts: []
    readonly property rect part: parts.length ? parts[parts.length - 1] : Qt.rect(0, 0, width, height)
    property point spot: Qt.point(width / 2, height / 2)
    property bool held: false       // the left button is down
    property bool fine: false       // the arrow keys are in use

    // The letters that are really on these keys. ScreenKeyboard knows them for every layout
    readonly property var letters: {
        const places = [];
        for (const first of [10, 24, 38, 52])
            for (let i = 0; i < 10; i++)
                places.push((ScreenKeyboard.levels[0][ScreenKeyboard.codes.indexOf(first + i)] ?? "").toUpperCase());
        return places;
    }

    function placeOf(event): int {
        const seen = event.text ? letters.indexOf(event.text.toUpperCase()) : -1;
        return seen >= 0 ? seen : Hints.place(event.nativeScanCode);
    }

    function go(x: real, y: real): void {
        const from = spot;
        spot = Qt.point(Math.max(0, Math.min(width - 1, x)), Math.max(0, Math.min(height - 1, y)));
        // Programs want to see that something is dragged, not only where it ends up
        for (let i = held ? 1 : 4; i <= 4; i++)
            Hypr.dispatch(`hl.dsp.cursor.move({ x = ${Math.round(screen.x + from.x + (spot.x - from.x) * i / 4)}, y = ${Math.round(screen.y + from.y + (spot.y - from.y) * i / 4)} })`);
    }

    function choose(place: int): void {
        const base = fine ? Qt.rect(0, 0, width, height) : part;
        if (base.width < 12)
            return;
        const w = base.width / 10, h = base.height / 4;
        const next = Qt.rect(base.x + (place % 10) * w, base.y + Math.floor(place / 10) * h, w, h);
        parts = fine ? [next] : [...parts, next];
        fine = false;
        go(next.x + w / 2, next.y + h / 2);
    }

    function hold(down: bool): void {
        held = down;
        Hypr.run(`require("aether-tools").hold(${down})`, null);
    }

    function press(event): void {
        const key = event.key, shift = event.modifiers & Qt.ShiftModifier, ctrl = event.modifiers & Qt.ControlModifier;
        const by = { [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] }[key];
        if (key === Qt.Key_Escape) {
            Hints.mode = "";
        } else if (key === Qt.Key_Return || key === Qt.Key_Enter) {
            if (held) {
                hold(false);
                Hints.mode = "";
            } else {
                Hints.click(shift ? "right" : ctrl ? "middle" : "left", 1);
            }
        } else if (key === Qt.Key_Tab) {
            Hints.click("left", 2);
        } else if (key === Qt.Key_Space) {
            hold(!held);
            parts = [];
            if (!held)
                Hints.mode = "";
        } else if (key === Qt.Key_Backspace) {
            parts = parts.slice(0, -1);
            fine = false;
            go(part.x + part.width / 2, part.y + part.height / 2);
        } else if (by) {
            const step = shift ? 1 : ctrl ? 60 : 10;
            fine = true;
            go(spot.x + by[0] * step, spot.y + by[1] * step);
        } else if (!ctrl && placeOf(event) >= 0) {
            choose(placeOf(event));
        }
    }

    Component.onCompleted: {
        ScreenKeyboard.users++;
        // From where the pointer is now
        Hypr.json("cursorpos", p => {
            if (p.x >= screen.x && p.x < screen.x + screen.width && p.y >= screen.y && p.y < screen.y + screen.height)
                spot = Qt.point(p.x - screen.x, p.y - screen.y);
        });
    }
    Component.onDestruction: {
        ScreenKeyboard.users--;
        if (held)
            Hypr.run(`require("aether-tools").hold(false)`, null);
    }

    screen: {
        const all = [...Quickshell.screens], first = Math.max(0, all.indexOf(Windows.screen));
        return all[(first + Hints.turn) % all.length];
    }
    onScreenChanged: parts = []
    color: "transparent"
    mask: Region {}
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "aether-draw"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    anchors { left: true; right: true; top: true; bottom: true }

    Item {
        focus: true
        Keys.onPressed: event => {
            event.accepted = true;
            win.press(event);
        }
    }

    // Darker around the part that counts now
    component Shade: Rectangle {
        visible: !win.fine
        color: Theme.alpha(Theme.surface, win.parts.length ? 0.45 : 0)
    }
    Shade { width: win.width; height: win.part.y }
    Shade { width: win.width; y: win.part.y + win.part.height; height: win.height - y }
    Shade { width: win.part.x; y: win.part.y; height: win.part.height }
    Shade { x: win.part.x + win.part.width; width: win.width - x; y: win.part.y; height: win.part.height }

    Item {
        id: map

        visible: !win.fine && win.part.width > 40
        x: win.part.x
        y: win.part.y
        width: win.part.width
        height: win.part.height

        Repeater {
            model: 40

            Rectangle {
                id: field
                required property int index

                x: (index % 10) * width
                y: Math.floor(index / 10) * height
                width: map.width / 10
                height: map.height / 4
                color: Theme.alpha(Theme.surface, win.parts.length ? 0.15 : 0.3)
                border.width: 1
                border.color: Theme.alpha(Theme.outline, 0.45)

                Rectangle {
                    anchors.centerIn: parent
                    width: Math.min(parent.width - 2, letter.implicitWidth + letter.font.pixelSize * 0.7)
                    height: Math.min(parent.height - 2, letter.implicitHeight + 2)
                    radius: 6
                    color: Theme.alpha(Theme.surface, 0.8)
                    visible: letter.visible
                }
                StyledText {
                    id: letter
                    anchors.centerIn: parent
                    visible: font.pixelSize > 7
                    text: win.letters[field.index] ?? ""
                    font.pixelSize: Math.min(26, field.width * 0.62, field.height * 0.5)
                    font.weight: 700
                    color: Theme.primary
                }
            }
        }
    }

    // Where the pointer is, once there is no map any more
    Rectangle {
        visible: !map.visible
        x: win.spot.x - width / 2
        y: win.spot.y - height / 2
        width: 44
        height: 44
        radius: 22
        color: "transparent"
        border.width: 3
        border.color: win.held ? Theme.tertiary : Theme.primary
    }

    StyledRect {
        anchors.horizontalCenter: parent.horizontalCenter
        y: win.spot.y > win.height * 0.7 ? Appearance.padding.large * 2 : win.height - height - Appearance.padding.large * 2
        width: Math.min(win.width - 20, help.implicitWidth + Appearance.padding.large * 2)
        height: help.implicitHeight + Appearance.padding.normal * 2
        color: Theme.panel(Theme.surface)
        border.width: 1
        border.color: Theme.outlineVariant

        RowLayout {
            id: help
            anchors.centerIn: parent
            spacing: Appearance.padding.large

            Repeater {
                model: win.held
                    ? [["Letters", "drag it there"], ["Arrows", "a little"], ["Space", "let go"], ["Esc", "end"]]
                    : [["Letters", "go there"], ["Arrows", "a little"], ["Enter", "click"], ["Shift Enter", "right-click"], ["Tab", "double-click"], ["Space", "hold and drag"], ["⌫", "back"]]

                RowLayout {
                    id: hint
                    required property var modelData
                    spacing: 6

                    StyledRect {
                        implicitWidth: cap.implicitWidth + 12
                        implicitHeight: cap.implicitHeight + 6
                        radius: Appearance.rounding.small
                        color: Theme.raised(Theme.surfaceContainerHighest)

                        StyledText {
                            id: cap
                            anchors.centerIn: parent
                            text: hint.modelData[0]
                            font.pixelSize: Appearance.font.small
                            font.weight: 600
                        }
                    }
                    StyledText {
                        text: hint.modelData[1]
                        font.pixelSize: Appearance.font.small
                        color: Theme.overSurfaceVariant
                    }
                }
            }
        }
    }
}

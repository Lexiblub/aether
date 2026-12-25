pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/**
 * The keyboard on the screen. It types through Hyprland, with the keys of your own layout,
 * so apps cannot tell it from a real one.
 */
Singleton {
    id: root

    property bool open: false
    property list<var> windows: []          // its window, so that touching it closes no panel
    property int height: 0                  // how much of the screen it takes away
    property int users: 0                   // how many keyboards are on a screen, also on the lock screen

    function toggle(): void {
        open = !open;
    }

    /** A text field got the focus or lost it. In tablet mode the keyboard comes and goes with it. */
    function follow(focused: bool): void {
        if (!focused) {
            leave.start();
            return;
        }
        leave.stop();
        if (Tablet.on && Config.screenKeyboard.auto && !open) {
            open = true;
            came = true;
        }
    }

    property bool came: false               // by itself, so it also leaves by itself
    onOpenChanged: {
        if (!open)
            came = false;
    }

    Timer {
        // Maybe the next text field gets the focus
        id: leave
        interval: 300
        onTriggered: {
            if (root.came)
                root.open = false;
        }
    }

    // ----- what is on the keys -----

    readonly property string layout: KeyboardLayout.list[KeyboardLayout.index] ?? "us"
    readonly property string variant: KeyboardLayout.variants[KeyboardLayout.index] ?? ""
    onLayoutChanged: file.pick()
    onVariantChanged: file.pick()

    /** The characters without a modifier, with Shift, with AltGr and with both, in the order of 'codes'. */
    property var levels: ["`1234567890-=qwertyuiop[]\\asdfghjkl;'<zxcvbnm,./", "~!@#$%^&*()_+QWERTYUIOP{}|ASDFGHJKL:\"<ZXCVBNM<>?"].map(l => Array.from(l))
    property var first: levels              // the same for your first layout
    readonly property list<int> codes: [49, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 51, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 94, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61]

    FileView {
        // All layouts of xkeyboard-config. Only read while there is a keyboard, and only one is kept
        id: file
        path: root.users > 0 ? `${Paths.data}/data/keyboards.json` : ""
        onLoaded: pick()

        function pick(): void {
            if (!loaded)
                return;
            const all = JSON.parse(text());
            const find = (layout, variant) => (all[layout]?.[variant] ?? all[layout]?.[""] ?? all.us[""]).map(l => Array.from(l));
            root.levels = find(root.layout, root.variant);
            root.first = find(KeyboardLayout.list[0] ?? "us", KeyboardLayout.variants[0] ?? "");
        }
    }

    // ----- typing -----

    readonly property var names: ({ BackSpace: 22, Tab: 23, Return: 36, Escape: 9, space: 65, Delete: 119, Up: 111, Down: 116, Left: 113, Right: 114, Home: 110, End: 115, PageUp: 112, PageDown: 117,
        F1: 67, F2: 68, F3: 69, F4: 70, F5: 71, F6: 72, F7: 73, F8: 74, F9: 75, F10: 76, F11: 95, F12: 96 })

    /** A key by its place. */
    function press(code: int, mods): void {
        if (code > 0)
            next({ code, mods });
    }

    // Everything arrives in the order in which it was typed, also if something takes longer
    property var queue: []

    function next(what): void {
        if (what)
            queue.push(what);
        while (queue.length && !writer.running) {
            const now = queue.shift();
            if (now.text) {
                while (queue[0]?.text)
                    now.text += queue.shift().text;
                writer.environment = { TEXT: now.text };
                writer.running = true;
            } else {
                Hypr.dispatch(`hl.dsp.send_shortcut({ mods = "${now.mods.join(" ")}", key = "code:${now.code}" })`);
            }
        }
    }

    /**
     * A character. Hyprland always types with your first layout, so with another one it is
     * looked up there. What is on no key of it goes through wtype, or through the clipboard.
     */
    function type(value: string, code: int, mods): void {
        const other = KeyboardLayout.index > 0, held = mods.filter(m => m === "CTRL" || m === "ALT");
        const level = other || !code ? first.findIndex(l => l.includes(value)) : -1;
        if (level >= 0)
            press(codes[first[level].indexOf(value)], [...held, ...(level % 2 ? ["SHIFT"] : []), ...(level > 1 ? ["MOD5"] : [])]);
        else if (code && (!other || held.length))
            press(code, mods);
        else
            next({ text: value });
    }

    Process {
        id: writer
        command: ["sh", "-c", 'command -v wtype >/dev/null || exit 1; printf %s "$TEXT" | wtype -']
        onExited: code => {
            if (code !== 0)
                Apps.insert(environment.TEXT);      // through the clipboard
            Qt.callLater(root.next, null);
        }
    }
}

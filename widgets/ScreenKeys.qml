import QtQuick
import qs.config
import qs.services
import qs.widgets

/**
 * A keyboard to touch, with what your layout has on its keys. It only says what was
 * pressed: its window sends that to the apps, and the lock screen puts it into its field.
 *
 * Every finger counts on its own, so fast typing with two thumbs works. A key counts when
 * the finger leaves it, or when the next one comes down. Hold a letter and slide to one of
 * its accents.
 */
Item {
    id: root

    property bool plain: false          // only what a password needs
    property real keyHeight: 52
    readonly property real gap: 5

    signal typed(string value, int code, var mods)      // code 0: no key has it
    signal pressed(string name, int code, var mods)     // "Return", "BackSpace"...
    signal hide()

    implicitHeight: grid.implicitHeight

    Component.onCompleted: ScreenKeyboard.users++
    Component.onDestruction: ScreenKeyboard.users--

    // ----- the keys -----

    readonly property var levels: ScreenKeyboard.levels
    readonly property bool hasMore: levels.slice(2).some(l => l.some((c, i) => c !== " " && (wide || i !== 37)))     // something with AltGr
    // The key between Shift and Z, if it has something that no other key has
    readonly property bool wide: {
        const extra = levels[0][37];
        return extra !== " " && !levels.slice(0, 2).some(l => l.some((c, i) => c === extra && i !== 37));
    }

    property var mods: ({ shift: 0, ctrl: 0, alt: 0, altgr: 0 })     // 1 = for one key, 2 = until you touch it again
    property bool caps: false
    property bool fn: false

    readonly property var rows: {
        const keys = (from, to) => Array.from({ length: to - from + 1 }, (_, i) => ({ at: from + i }));
        const arrow = (name, icon) => ({ name, icon, again: true });
        return [
            fn ? [{ name: "Escape", text: "Esc" }, ...Array.from({ length: 12 }, (_, i) => ({ name: `F${i + 1}`, text: `F${i + 1}` })), { name: "Delete", text: "Del", size: 2, again: true }]
                : [...keys(0, 12), { name: "BackSpace", icon: "backspace", size: 2, again: true }],
            [{ name: "Tab", icon: "keyboard_tab", size: 1.5 }, ...keys(13, 24), wide ? { name: "Delete", text: "Del", size: 1.5, again: true } : { at: 25, size: 1.5 }],
            [{ mod: "caps", icon: "keyboard_capslock", size: 1.75 }, ...keys(26, 36), ...(wide ? [{ at: 25 }] : []), { name: "Return", icon: "keyboard_return", size: wide ? 1.25 : 2.25 }],
            [{ mod: "shift", icon: "shift", size: wide ? 1.25 : 2.25 }, ...(wide ? [{ at: 37 }] : []), ...keys(38, 47),
                fn ? arrow("PageUp", "keyboard_double_arrow_up") : arrow("Up", "keyboard_arrow_up"), { mod: "shift", icon: "shift", size: 1.75 }],
            [...(plain ? [] : [{ mod: "fn", text: "Fn", size: 1.25 }, { mod: "ctrl", text: "Ctrl", size: 1.25 }, { name: "Super", icon: "apps", size: 1.25 }, { mod: "alt", text: "Alt", size: 1.25 }]),
                { name: "space", size: 15 - (plain ? 0 : 5) - (hasMore ? 1.25 : 0) - 4.25, again: true }, ...(hasMore ? [{ mod: "altgr", text: "AltGr", size: 1.25 }] : []),
                fn ? arrow("Home", "first_page") : arrow("Left", "keyboard_arrow_left"), fn ? arrow("PageDown", "keyboard_double_arrow_down") : arrow("Down", "keyboard_arrow_down"),
                fn ? arrow("End", "last_page") : arrow("Right", "keyboard_arrow_right"), { name: "hide", icon: "keyboard_hide", size: 1.25 }]
        ];
    }

    function isLetter(at: int): bool {
        return levels[0][at].toUpperCase() === levels[1][at] && levels[0][at] !== levels[1][at];
    }

    function levelOf(at: int): int {
        return ((mods.shift > 0) !== (caps && isLetter(at)) ? 1 : 0) + (mods.altgr > 0 ? 2 : 0);
    }

    function face(at: int): string {
        return levels[levelOf(at)]?.[at] ?? " ";
    }

    // ----- what happens -----

    property var fingers: ({})      // { "<id>": key }
    property var waiting: null      // the letter that is down and not typed yet
    property var held: ({})         // modifiers under a finger: { shift: "used" | "" }

    function setMod(name: string, value: int): void {
        mods = Object.assign({}, mods, { [name]: value });
    }

    function active(): var {
        return ["ctrl", "alt"].filter(m => mods[m] > 0).map(m => m.toUpperCase());
    }

    function withLevel(level: int): var {
        return [...(level % 2 ? ["SHIFT"] : []), ...(level > 1 ? ["MOD5"] : [])];
    }

    /** One-time modifiers are done after a key. */
    function done(): void {
        const next = Object.assign({}, mods);
        for (const m of Object.keys(next)) {
            if (held[m] !== undefined)
                held[m] = "used";
            else if (next[m] === 1)
                next[m] = 0;
        }
        mods = next;
    }

    function finish(): void {
        const key = waiting;
        waiting = null;
        hold.stop();
        if (!key)
            return;
        if (more.list.length) {
            const pick = more.list[more.index];
            more.list = [];
            const level = levels.findIndex(l => l.includes(pick));
            if (pick)
                typed(pick, level < 0 ? 0 : ScreenKeyboard.codes[levels[level].indexOf(pick)], level < 0 ? [] : withLevel(level));
        } else {
            const at = key.modelData.at, level = levelOf(at), value = face(at);
            if (value !== " ")
                typed(value, ScreenKeyboard.codes[at], [...active(), ...withLevel(level)]);
        }
        done();
    }

    function strike(key): void {
        const name = key.modelData.name;
        pressed(name, ScreenKeyboard.names[name] ?? 0, [...active(), ...(mods.shift > 0 ? ["SHIFT"] : [])]);
        done();
    }

    function down(id: string, key): void {
        finish();
        if (!key)
            return;
        fingers[id] = key;
        key.down = true;
        const what = key.modelData;
        if (what.at !== undefined) {
            waiting = key;
            hold.restart();
        } else if (what.mod === "caps") {
            caps = !caps;
        } else if (what.mod === "fn") {
            // It makes new keys, so this one is gone afterwards
            delete fingers[id];
            fn = !fn;
        } else if (what.mod) {
            key.before = mods[what.mod];
            held[what.mod] = "";
            setMod(what.mod, Math.max(1, key.before));
        } else if (what.name === "hide") {
            key.down = false;
            delete fingers[id];
            hide();
        } else {
            strike(key);
            if (what.again) {
                again.key = key;
                again.interval = 420;
                again.restart();
            }
        }
    }

    function up(id: string): void {
        const key = fingers[id];
        if (!key)
            return;
        delete fingers[id];
        key.down = false;
        const mod = key.modelData.mod;
        if (key === waiting) {
            finish();
        } else if (key === again.key) {
            again.stop();
        } else if (mod && mod !== "caps") {
            const used = held[mod] === "used", now = Date.now();
            delete held[mod];
            if (used)
                setMod(mod, 0);
            else if (key.before === 0)
                setMod(mod, 1);
            else
                setMod(mod, key.before === 1 && now - key.at < 400 ? 2 : 0);    // two quick touches lock it
            key.at = now;
        }
    }

    Timer {
        id: again
        property var key: null
        repeat: true
        onTriggered: {
            interval = 45;
            root.strike(key);
        }
    }

    // ----- accents and other relatives of a letter -----

    readonly property var relatives: ({
        a: "áàâäãåāąæ", c: "çćč", d: "ďđð", e: "éèêëēęėě€", g: "ğģ", i: "íìîïīįı", k: "ķ", l: "łļľ", n: "ñńňņ", o: "óòôöõøōœő", r: "řŕ", s: "ßśšş", t: "ťţþ", u: "úùûüūůűų", y: "ýÿ", z: "žźż",
        "-": "–—•", "'": "’‘‚", "\"": "“”„«»", ".": "…·", "?": "¿", "!": "¡", "$": "€£¥¢", "0": "°", "1": "¹½¼", "2": "²", "3": "³", "+": "±", "=": "≠≈", "/": "÷\\", "*": "×"
    })

    Timer {
        id: hold
        interval: 380
        onTriggered: {
            const at = root.waiting.modelData.at, shown = root.face(at), small = shown.toLowerCase();
            const own = root.levels.map(l => l[at]).filter(c => c !== " " && c.toLowerCase() !== small);
            // The letter itself comes first and is chosen, so a slow touch does no harm
            const all = [shown, ...Array.from(root.relatives[small] ?? "").map(c => shown !== small && c !== "ß" ? c.toUpperCase() : c), ...own];
            const list = all.filter((c, i) => all.indexOf(c) === i);
            if (list.length > 1) {
                const spot = root.waiting.mapToItem(root, 0, 0);
                more.index = 0;
                more.list = list;
                more.x = Math.max(0, Math.min(root.width - more.width, spot.x));
                more.y = spot.y > root.keyHeight ? spot.y - more.height - 6 : spot.y + root.keyHeight + 6;
            }
        }
    }

    Column {
        id: grid
        readonly property real unit: (root.width + root.gap) / 15
        spacing: root.gap

        Repeater {
            id: lines
            model: root.rows

            Row {
                id: line
                required property var modelData
                spacing: root.gap

                Repeater {
                    model: line.modelData

                    Rectangle {
                        id: key
                        required property var modelData
                        property bool down: false
                        property int before: 0      // for a modifier: how it was when it was touched
                        property real at: 0         // and when it was touched last
                        readonly property bool letter: modelData.at !== undefined
                        readonly property bool on: modelData.mod === "caps" ? root.caps : modelData.mod === "fn" ? root.fn : modelData.mod ? root.mods[modelData.mod] > 0 : false
                        readonly property color ink: down ? Theme.overPrimary : on ? Theme.overPrimaryContainer : Theme.overSurface

                        width: (modelData.size ?? 1) * grid.unit - root.gap
                        height: root.keyHeight
                        radius: Appearance.rounding.small
                        color: down ? Theme.primary : on ? Theme.primaryContainer : Theme.raised(letter || modelData.name === "space" ? Theme.surfaceContainerHighest : Theme.surfaceContainer)
                        border.width: modelData.mod && root.mods[modelData.mod] === 2 ? 2 : 0
                        border.color: Theme.primary

                        Text {
                            anchors.centerIn: parent
                            textFormat: Text.PlainText
                            visible: !key.modelData.icon
                            text: key.letter ? root.face(key.modelData.at) : key.modelData.text ?? ""
                            color: key.ink
                            font.family: Appearance.font.family
                            font.pixelSize: key.letter ? root.keyHeight * 0.4 : root.keyHeight * 0.27
                            font.weight: key.letter ? 400 : 500
                        }
                        Text {
                            // What Shift would give, for keys that are no letters
                            readonly property string other: key.letter && !root.isLetter(key.modelData.at) && root.levelOf(key.modelData.at) === 0 ? root.levels[1][key.modelData.at] : ""
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 5
                            textFormat: Text.PlainText
                            visible: other !== "" && other !== " "
                            text: other
                            color: key.down ? key.ink : Theme.overSurfaceVariant
                            font.family: Appearance.font.family
                            font.pixelSize: root.keyHeight * 0.22
                        }
                        MaterialIcon {
                            anchors.centerIn: parent
                            visible: !!key.modelData.icon
                            text: key.modelData.icon ?? ""
                            color: key.ink
                            font.pixelSize: root.keyHeight * 0.4
                        }
                    }
                }
            }
        }
    }

    MultiPointTouchArea {
        anchors.fill: parent
        minimumTouchPoints: 1
        maximumTouchPoints: 10

        function keyAt(x: real, y: real): var {
            const line = lines.itemAt(Math.max(0, Math.min(4, Math.floor(y / (root.keyHeight + root.gap)))));
            return line.childAt(x, 5) ?? line.childAt(x - root.gap, 5);     // between two keys counts for the left one
        }

        onPressed: points => points.forEach(p => root.down(`${p.pointId}`, keyAt(p.x, p.y)))
        onReleased: points => points.forEach(p => root.up(`${p.pointId}`))
        onCanceled: points => points.forEach(p => root.up(`${p.pointId}`))
        onUpdated: points => {
            if (more.list.length)
                for (const p of points)
                    if (root.fingers[`${p.pointId}`] === root.waiting) {
                        const i = Math.floor((p.x - more.x - 4) / more.cell);
                        const near = p.y > more.y - root.keyHeight && p.y < more.y + more.height + root.keyHeight * 1.6;
                        more.index = near ? Math.max(0, Math.min(more.list.length - 1, i)) : -1;
                    }
        }
    }

    Rectangle {
        id: more
        property var list: []
        property int index: 0
        readonly property real cell: Math.max(40, root.keyHeight * 0.85)

        visible: list.length > 0
        width: list.length * cell + 8
        height: root.keyHeight + 8
        radius: Appearance.rounding.small
        color: Theme.surfaceContainerHigh
        border.width: 1
        border.color: Theme.outline

        Row {
            x: 4
            y: 4
            Repeater {
                model: more.list
                Rectangle {
                    required property string modelData
                    required property int index
                    width: more.cell
                    height: root.keyHeight
                    radius: Appearance.rounding.small
                    color: index === more.index ? Theme.primary : "transparent"
                    Text {
                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: parent.modelData
                        color: parent.index === more.index ? Theme.overPrimary : Theme.overSurface
                        font.family: Appearance.font.family
                        font.pixelSize: root.keyHeight * 0.4
                    }
                }
            }
        }
    }
}

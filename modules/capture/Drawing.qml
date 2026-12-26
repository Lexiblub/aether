import QtQuick
import qs.config
import qs.services

/** Where you draw: on a picture, or on nothing. Holds what was drawn, and takes it back. */
Item {
    id: root

    property string tool: "arrow"
    property color ink: "#e5484d"
    property real thickness: 5          // in units of the picture
    property Item picture: null

    property var marks: []
    property var undone: []
    property var current: null          // the one that is being drawn
    property int chosen: -1             // the one that is being moved
    readonly property bool writing: writer.visible

    signal written()                    // the keyboard is free again

    // The part that is left after cutting
    readonly property rect shown: {
        const cut = marks.filter(m => m.kind === "crop").pop();
        return cut ? Qt.rect(cut.x, cut.y, cut.w, cut.h) : Qt.rect(0, 0, width, height);
    }

    function add(mark): void {
        marks = [...marks, mark];
        undone = [];
    }

    function undo(): void {
        chosen = -1;
        if (writing)
            return writer.stop();
        if (!marks.length)
            return;
        undone = [...undone, marks[marks.length - 1]];
        marks = marks.slice(0, -1);
    }

    function redo(): void {
        if (!undone.length)
            return;
        marks = [...marks, undone[undone.length - 1]];
        undone = undone.slice(0, -1);
    }

    function clear(): void {
        chosen = -1;
        undone = [];
        marks = [];
    }

    function removeChosen(): void {
        if (chosen >= 0)
            marks = marks.filter((m, i) => i !== chosen);
        chosen = -1;
    }

    /** Text that is still being written counts, too. */
    function finish(): void {
        chosen = -1;
        writer.finish();
    }

    function around(mark): rect {
        const dx = mark.dx ?? 0, dy = mark.dy ?? 0, s = mark.size;
        if (mark.points) {
            const xs = mark.points.map(p => p.x), ys = mark.points.map(p => p.y);
            const x = Math.min(...xs), y = Math.min(...ys);
            return Qt.rect(x + dx - s * 2, y + dy - s * 2, Math.max(...xs) - x + s * 4, Math.max(...ys) - y + s * 4);
        }
        if (mark.kind === "number")
            return Qt.rect(mark.x + dx - s * 4.5, mark.y + dy - s * 4.5, s * 9, s * 9);
        if (mark.kind === "text")
            return Qt.rect(mark.x + dx, mark.y + dy, s * 4.2 * Math.max(...mark.text.split("\n").map(l => l.length)), s * 8.5 * mark.text.split("\n").length);
        return Qt.rect(mark.x + dx, mark.y + dy, mark.w, mark.h);
    }

    function markAt(x: real, y: real): int {
        for (let i = marks.length - 1; i >= 0; i--) {
            const r = around(marks[i]);
            if (marks[i].kind !== "crop" && x >= r.x && y >= r.y && x <= r.x + r.width && y <= r.y + r.height)
                return i;
        }
        return -1;
    }

    Repeater {
        model: root.marks

        Mark {
            required property var modelData
            mark: modelData
            picture: root.picture
        }
    }

    Mark {
        visible: root.current !== null
        mark: root.current ?? { kind: "" }
        picture: root.picture
    }

    Rectangle {
        // The part that will be left
        visible: root.current?.kind === "crop"
        x: root.current?.x ?? 0
        y: root.current?.y ?? 0
        width: root.current?.w ?? 0
        height: root.current?.h ?? 0
        color: "#30ffffff"
        border.width: Math.max(1, root.thickness / 2)
        border.color: Theme.primary
    }

    Rectangle {
        readonly property rect place: root.chosen >= 0 && root.marks[root.chosen] ? root.around(root.marks[root.chosen]) : Qt.rect(0, 0, 0, 0)
        visible: root.chosen >= 0
        x: place.x
        y: place.y
        width: place.width
        height: place.height
        color: "transparent"
        border.width: Math.max(1, root.thickness / 3)
        border.color: Theme.primary
    }

    MouseArea {
        id: mouse

        property point from: Qt.point(0, 0)

        anchors.fill: parent
        cursorShape: root.tool === "text" ? Qt.IBeamCursor : root.tool === "move" ? Qt.OpenHandCursor : Qt.CrossCursor

        onPressed: event => {
            writer.finish();
            from = Qt.point(event.x, event.y);
            const base = { kind: root.tool, color: root.ink.toString(), size: root.thickness };
            if (root.tool === "move")
                root.chosen = root.markAt(event.x, event.y);
            else if (root.tool === "text")
                writer.start(event.x, event.y);
            else if (root.tool === "number")
                root.add(Object.assign(base, { x: event.x, y: event.y, n: Math.max(0, ...root.marks.filter(m => m.kind === "number").map(m => m.n)) + 1 }));
            else if (["pen", "marker", "line", "arrow"].includes(root.tool))
                root.current = Object.assign(base, { points: [Qt.point(event.x, event.y)] });
            else
                root.current = Object.assign(base, { x: event.x, y: event.y, w: 0, h: 0 });
        }
        onPositionChanged: event => {
            if (root.tool === "move" && root.chosen >= 0) {
                const dx = event.x - from.x, dy = event.y - from.y;
                from = Qt.point(event.x, event.y);
                root.marks = root.marks.map((m, i) => i === root.chosen ? Object.assign({}, m, { dx: (m.dx ?? 0) + dx, dy: (m.dy ?? 0) + dy }) : m);
                return;
            }
            const now = root.current;
            if (!now)
                return;
            if (!now.points) {
                let w = event.x - from.x, h = event.y - from.y;
                if (event.modifiers & Qt.ShiftModifier && now.kind !== "crop")     // as wide as high
                    w = Math.sign(w || 1) * Math.max(Math.abs(w), Math.abs(h)), h = Math.sign(h || 1) * Math.abs(w);
                root.current = Object.assign({}, now, { x: Math.min(from.x, from.x + w), y: Math.min(from.y, from.y + h), w: Math.abs(w), h: Math.abs(h) });
                return;
            }
            let to = Qt.point(event.x, event.y);
            if (now.kind === "line" || now.kind === "arrow" || event.modifiers & Qt.ShiftModifier) {
                if (event.modifiers & Qt.ShiftModifier) {       // straight, or at 45 degrees
                    const a = Math.round(Math.atan2(to.y - from.y, to.x - from.x) / (Math.PI / 4)) * Math.PI / 4, l = Math.hypot(to.x - from.x, to.y - from.y);
                    to = Qt.point(from.x + Math.cos(a) * l, from.y + Math.sin(a) * l);
                }
                root.current = Object.assign({}, now, { points: [now.points[0], to] });
                return;
            }
            const last = now.points[now.points.length - 1];
            if (Math.hypot(to.x - last.x, to.y - last.y) > root.thickness / 2)
                root.current = Object.assign({}, now, { points: [...now.points, to] });
        }
        onReleased: {
            const now = root.current;
            root.current = null;
            if (!now || !now.points && (now.w < 3 || now.h < 3) || now.kind !== "pen" && now.points && now.points.length < 2)
                return;
            if (now.kind === "crop") {
                const x = Math.max(root.shown.x, Math.round(now.x)), y = Math.max(root.shown.y, Math.round(now.y));
                now.w = Math.round(Math.min(root.shown.x + root.shown.width, now.x + now.w) - x);
                now.h = Math.round(Math.min(root.shown.y + root.shown.height, now.y + now.h) - y);
                now.x = x;
                now.y = y;
            }
            root.add(now);
        }
    }

    TextEdit {
        id: writer
        onActiveFocusChanged: ScreenKeyboard.follow(activeFocus)

        function start(at: real, under: real): void {
            x = at;
            y = under - font.pixelSize * 0.6;
            text = "";
            visible = true;
            forceActiveFocus();
        }

        function stop(): void {
            if (!visible)
                return;
            visible = false;
            text = "";
            root.written();
        }

        function finish(): void {
            if (visible && text.trim())
                root.add({ kind: "text", color: root.ink.toString(), size: root.thickness, x, y, text });
            stop();
        }

        visible: false
        color: root.ink
        textFormat: TextEdit.PlainText
        font.family: Appearance.font.family
        font.pixelSize: root.thickness * 7
        font.weight: 600
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape || event.key === Qt.Key_Return && !(event.modifiers & Qt.ShiftModifier)) {
                finish();
                event.accepted = true;
            }
        }
    }
}

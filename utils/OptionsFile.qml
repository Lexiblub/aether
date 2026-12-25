import Quickshell.Io
import QtQuick

/**
 * Options in a JSON file, which you and the shell may both change.
 *
 * Quickshell puts the options back to what it just wrote or read, as soon as that is done.
 * If one changed in the meantime, it would be lost. So everything that changes together is
 * written together a moment later, in one go, and an old state is never read back.
 *
 * With 'onlyChanges', only what differs from the defaults is written. Then the file shows what
 * you changed, and a new version can bring better defaults. What is not in the file has its default.
 */
FileView {
    id: root

    property bool hold: false           // does not write, for example because of a typing mistake in the file
    property bool read: false           // at least once
    property bool reading: false
    property bool onlyChanges: false
    property var usual: null            // the defaults, as values() has them

    readonly property Timer soon: Timer {
        interval: 250
        onTriggered: root.save()
    }

    function save(): void {
        soon.stop();
        reading = false;                // writing stops it
        if (hold)
            return;
        if (!usual)
            return writeAdapter();
        const now = values(), text = `${JSON.stringify(nested(Object.keys(now).filter(path => now[path] !== usual[path]), now), null, 4)}\n`;
        if (text !== this.text())
            setText(text);
    }

    /** All options with their values as JSON: { "bar.position": "\"left\"" }. */
    function values(): var {
        const out = {};
        const look = (object, place) => {
            for (const name of Object.keys(object)) {
                const value = object[name];
                if (name === "objectName" || typeof value === "function" || value === undefined)
                    continue;
                if (value !== null && typeof value === "object" && "objectNameChanged" in value)
                    look(value, `${place}${name}.`);
                else
                    out[place + name] = JSON.stringify(value);
            }
        };
        look(adapter, "");
        return out;
    }

    /** Some of them the way they are in the file: { bar: { position: "left" } }. */
    function nested(paths, values): var {
        const out = {};
        for (const path of paths) {
            const parts = path.split("."), name = parts.pop();
            let place = out;
            for (const part of parts)
                place = place[part] = place[part] ?? {};
            place[name] = JSON.parse(values[path]);
        }
        return out;
    }

    function put(path: string, value): void {
        const parts = path.split("."), name = parts.pop();
        let place = adapter;
        for (const part of parts)
            place = place[part];
        place[name] = value;
    }

    /** What somebody took out of the file gets its default back. */
    function fill(): void {
        let there;
        try {
            there = JSON.parse(text());
        } catch (e) {
            return;
        }
        const now = values();
        for (const path of Object.keys(now))
            if (now[path] !== usual[path] && path.split(".").reduce((place, part) => place?.[part], there) === undefined)
                put(path, JSON.parse(usual[path]));
    }

    /** Reads what another program changed, unless there is something newer here. */
    function refresh(): void {
        if (soon.running)
            return;
        reading = true;
        reload();
    }

    blockWrites: true
    atomicWrites: true
    printErrors: false
    onFileChanged: refresh()
    onLoaded: {
        reading = false;
        if (usual && read)
            fill();
    }
    onLoadFailed: reading = false
    onAdapterUpdated: reading ? save() : soon.restart()

    Component.onCompleted: {
        if (onlyChanges)
            usual = values();               // the file is not read yet
        waitForJob();                       // before anyone sees the defaults, or changes one of them
        read = true;
    }
    Component.onDestruction: {
        if (soon.running)
            save();
    }
}

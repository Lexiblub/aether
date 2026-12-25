pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils
import "../utils/Fuzzy.js" as Fuzzy

/**
 * Extensions: small programs in QML that add something to Aether. Each one is a folder in
 * ~/.config/aether/plugins, or in the plugins folder of Aether itself. docs/EXTENDING.md
 * tells how to write one. Its plugin.json says what is in it:
 *
 *   bar        a piece of the bar
 *   widget     something for the desktop
 *   main       works in the background. It may have a list of 'actions', a list of 'tiles',
 *              and functions for the launcher: 'results(text)' and 'forFile(path)'
 *   settings   options for the settings page
 *
 * An extension can do everything that you can do. So nothing of it is read or run, except
 * for plugin.json, before you switch it on.
 */
Singleton {
    id: root

    property var list: []         // { id, name, description, icon, author, version, own, folder, bar, widget, main, settings }
    readonly property var problems: Object.assign({}, unreadable, mistakes)     // { id: what is wrong with it }
    property var unreadable: ({})       // because of their plugin.json
    property var mistakes: ({})         // in the program itself
    property var mains: ({})            // { id: the object that works in the background }
    property bool looked: false

    readonly property var active: list.filter(p => Config.plugins.on.includes(p.id))
    readonly property var actions: active.reduce((all, p) => [...all, ...(mains[p.id]?.actions ?? [])], [])
    readonly property var tiles: active.reduce((all, p) => [...all, ...(mains[p.id]?.tiles ?? [])], [])
    readonly property var pieces: active.filter(p => p.bar).map(p => ({ id: `plugin:${p.id}`, name: p.name, icon: p.icon, desc: p.description, file: p.bar }))
    readonly property var widgets: active.filter(p => p.widget).map(p => ({ id: `plugin:${p.id}`, name: p.name, icon: p.icon, file: p.widget, card: p.card, shadow: p.shadow }))

    function find(id: string): var {
        return list.find(p => p.id === id) ?? null;
    }

    function set(id: string, on: bool): void {
        Config.plugins.on = on ? [...Config.plugins.on.filter(p => p !== id), id] : Config.plugins.on.filter(p => p !== id);
        // The first time, its piece goes into the bar. After that it stays where you put it
        const piece = `plugin:${id}`;
        if (on && find(id)?.bar && !["start", "center", "end"].some(part => Config.bar[part].includes(piece)))
            Config.bar.end = [piece, ...Config.bar.end];
    }

    // ----- for the extensions themselves -----

    /** A file of an extension, for Process and the like. */
    function path(id: string, file: string): string {
        return `${find(id)?.folder}/${file}`;
    }

    /** What fits to a text, the best first: [{ item, score }]. 'keysOf' tells what to compare with. */
    function rank(text: string, items: var, keysOf: var): var {
        return Fuzzy.rank(text, items, keysOf);
    }

    function option(id: string, key: string, otherwise: var): var {
        return Config.plugins.options[id]?.[key] ?? otherwise;
    }

    /** Opens its options in the settings app. */
    function settings(id: string): void {
        Visibilities.open("settings", `extensions/${find(id)?.name ?? ""}`);
    }

    function setOption(id: string, key: string, value: var): void {
        Config.plugins.options = Object.assign({}, Config.plugins.options, { [id]: Object.assign({}, Config.plugins.options[id], { [key]: value }) });
    }

    /** What the extensions find for the launcher. */
    function results(text: string): var {
        return ask("results", text);
    }

    /** What they can do with a file. */
    function forFile(path: string): var {
        return ask("forFile", path);
    }

    function ask(what: string, text: string): var {
        const all = [];
        for (const p of active) {
            try {
                if (mains[p.id]?.[what])
                    all.push(...mains[p.id][what](text));
            } catch (e) {
                console.warn(`The extension ${p.id} has a mistake: ${e}`);
            }
        }
        return all;
    }

    // ----- find them -----

    /** Reads which ones there are. */
    function look(): void {
        reader.running = true;
    }

    Process {
        id: reader
        running: Config.plugins.on.length > 0
        command: ["sh", "-c", 'for folder; do cd "$folder" 2>/dev/null || continue; for f in */plugin.json; do [ -f "$f" ] && printf "\\n=%s/%s\\n" "$folder" "${f%/plugin.json}" && cat -- "$f"; done; done; true', "sh",
            `${Paths.data}/plugins`, `${Paths.config}/plugins`]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = {}, wrong = {};
                for (const block of text.split(/^=/m).slice(1)) {
                    const line = block.indexOf("\n"), folder = block.slice(0, line), id = folder.split("/").pop();
                    if (!/^[\w.-]+$/.test(id))
                        continue;
                    let said = {};
                    try {
                        said = JSON.parse(block.slice(line));
                    } catch (e) {
                        wrong[id] = "There is a mistake in its plugin.json";
                    }
                    const file = name => /^[\w\/-]+\.qml$/.test(said[name] ?? "") ? Paths.url(`${folder}/${said[name]}`) : "";
                    found[id] = { id, folder, own: folder.startsWith(Paths.config), name: `${said.name || id}`, description: `${said.description ?? ""}`, icon: `${said.icon || "extension"}`,
                        author: `${said.author ?? ""}`, version: `${said.version ?? ""}`, needs: `${said.needs ?? ""}`, card: said.card !== false, shadow: said.shadow !== false,
                        bar: file("bar"), widget: file("widget"), main: file("main"), settings: file("settings") };
                }
                root.unreadable = wrong;
                root.list = Object.values(found).sort((a, b) => a.name.toLowerCase().localeCompare(b.name.toLowerCase()));
                root.looked = true;
            }
        }
    }

    // ----- start and stop them -----

    readonly property string wanted: active.map(p => p.id).join()
    onWantedChanged: {
        const next = {};
        for (const id of Object.keys(mains)) {
            if (active.some(p => p.id === id))
                next[id] = mains[id];
            else
                mains[id].destroy();
        }
        const wrong = {};
        for (const p of active) {
            // Look for mistakes in its parts, to be able to tell about them. The settings follow when somebody opens them
            for (const file of [p.bar, p.widget, p.main]) {
                const part = file ? Qt.createComponent(file) : null;
                if (part?.status === Component.Error)
                    wrong[p.id] = part.errorString().replace(/file:\/\/\S*\//g, "").trim();
                else if (part && file === p.main && !next[p.id])
                    next[p.id] = part.createObject(root);
            }
            if (wrong[p.id])
                console.warn(`The extension ${p.id} has a mistake: ${wrong[p.id]}`);
        }
        mistakes = wrong;
        mains = next;
    }
}

pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/**
 * What the settings app changes about Hyprland. Only the changes are kept, in
 * ~/.config/aether/hyprland.json, so everything else stays the way your own config says.
 * Hyprland reads them from hyprland.lua next to it (see hypr/aether-settings.lua).
 */
Singleton {
    id: root

    property alias options: store.options          // { "general.gaps_in": 5 }
    property alias monitors: store.monitors        // { "desc:<description>": { mode, scale, ... } }
    property alias devices: store.devices          // { "<name>": { ... } }
    property alias rules: store.rules              // [{ app, title, ...effects }]
    property alias workspaces: store.workspaces    // { "<workspace>": { layout, monitor, name } }
    property alias binds: store.binds              // [{ keys, action or command or other ("obs:record", a shortcut of another program), desc }]
    property alias unbinds: store.unbinds          // ["SUPER + C"]
    property alias autostart: store.autostart      // [{ command, on }]
    property alias environment: store.environment  // { NAME: "value" }
    property alias animations: store.animations    // the name of a style, "" = your own

    // What Hyprland uses right now, for the options that a page asked for with read()
    property var current: ({})

    // ----- options -----

    function read(paths): void {
        for (const path of paths)
            Hypr.json(`getoption ${path.replace(/\./g, ":")}`, answer => {
                current = Object.assign({}, current, { [path]: root.value(answer) });
            });
    }

    function value(answer): var {
        for (const kind of ["int", "float", "bool", "vec2", "css", "gradient", "str"])
            if (answer[kind] !== undefined)
                return answer[kind] === "[[EMPTY]]" ? "" : answer[kind];
        return undefined;
    }

    function isSet(path: string): bool {
        return options[path] !== undefined;
    }

    /** Changes an option at once, and for good. */
    function set(path: string, value): void {
        change("options", Object.assign({}, options, { [path]: value }));
        current = Object.assign({}, current, { [path]: value });
        waiting[path] = value;
        apply.start();
    }

    function reset(paths): void {
        const rest = Object.assign({}, options);
        for (const path of [].concat(paths))
            delete rest[path];
        change("options", rest);
        reload(() => read([].concat(paths)));
    }

    property var waiting: ({})

    Timer {
        // A slider sends many values
        id: apply
        interval: 40
        onTriggered: {
            Hypr.run(`hl.config(${Hypr.lua(root.nested(root.waiting))})`);
            root.waiting = {};
        }
    }

    /** { "a.b": 1 } as { a: { b: 1 } } */
    function nested(flat): var {
        const out = {};
        for (const path of Object.keys(flat)) {
            const parts = path.split(".");
            let place = out;
            for (const part of parts.slice(0, -1))
                place = place[part] = place[part] ?? {};
            place[parts[parts.length - 1]] = flat[path];
        }
        return out;
    }

    // ----- everything else -----

    /** Saves one of the lists above. Hyprland reads it with the next reload(). */
    function change(what: string, value): void {
        store[what] = value;
        save.restart();
    }

    /** Saves and lets Hyprland read its config again. */
    function changeNow(what: string, value): void {
        change(what, value);
        reload(null);
    }

    function reload(done): void {
        write();
        reloadSoon.done = done;
        reloadSoon.restart();
    }

    /** For options of Aether that its Lua files read. They have to be saved first. */
    function readAgain(): void {
        later.restart();
    }

    Timer {
        id: later
        interval: 800
        onTriggered: root.reload(null)
    }

    Timer {
        id: reloadSoon
        property var done
        interval: 30
        onTriggered: Hypr.request("reload", () => {
            if (done)
                done();
        })
    }

    Timer {
        id: save
        interval: 400
        onTriggered: root.write()
    }

    function write(): void {
        save.stop();
        file.writeAdapter();
        script.setText(source());
    }

    /** A regular expression that fits exactly this text, for Hyprland's rules. */
    function exactly(text: string): string {
        return `^${text.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")}$`;
    }

    function source(): string {
        const lua = Hypr.lua;
        const lines = [
            "-- Written by Aether's settings app, which overwrites this file. Change things there,",
            "-- or in your own hyprland.lua.",
            "local function try(f, ...) local ok, err = pcall(f, ...) if not ok then print(\"aether settings: \" .. tostring(err)) end end"
        ];
        for (const name of Object.keys(environment))
            lines.push(`try(hl.env, ${lua(name)}, ${lua(environment[name])})`);
        // One by one: if Hyprland drops an option in a new version, the others still count
        for (const path of Object.keys(options))
            lines.push(`try(hl.config, ${lua(nested({ [path]: options[path] }))})`);
        for (const line of AnimationStyles.lua(animations))
            lines.push(`try(${line})`);
        for (const name of Object.keys(monitors))
            lines.push(`try(hl.monitor, ${lua(Object.assign({ output: name }, monitors[name]))})`);
        for (const name of Object.keys(devices))
            lines.push(`try(hl.device, ${lua(Object.assign({ name }, devices[name]))})`);
        for (const name of Object.keys(workspaces))
            lines.push(`try(hl.workspace_rule, ${lua(Object.assign({ workspace: name }, workspaces[name]))})`);
        rules.forEach((rule, i) => lines.push(`try(hl.window_rule, ${lua(windowRule(rule, i))})`));
        // By place and not by character: on a French keyboard, 1 needs Shift
        for (let n = 1; n <= 10 && Config.windows.ownWorkspaces; n++) {
            for (const [mods, what] of [["SUPER + ", "go"], ["SUPER + SHIFT + ", "take"]]) {
                lines.push(`try(hl.unbind, "${mods}${n % 10}")`, `try(hl.unbind, "${mods}code:${n + 9}")`);
                lines.push(`try(hl.bind, "${mods}code:${n + 9}", function() require("aether-tools").${what}(${n}) end, { description = "${what === "go" ? "Go" : "Take the window"} to workspace ${n} of this screen" })`);
            }
        }
        for (const keys of unbinds)
            lines.push(`try(hl.unbind, ${lua(keys)})`);
        for (const bind of binds)
            if (bind.keys && (bind.action || bind.command || bind.other))
                lines.push(`try(hl.bind, ${lua(bind.keys)}, ${bindTarget(bind)}, ${lua({ description: bind.desc || Actions.find(bind.action)?.name || bind.command })})`);
        return `${lines.join("\n")}\n`;
    }

    function windowRule(rule, i: int): var {
        const match = {};
        if (rule.app)
            match.class = exactly(rule.app);
        if (rule.title)
            match.title = rule.title;
        const all = Object.assign({ name: `aether-settings-${i}`, match }, rule);
        delete all.app;
        delete all.title;
        return all;
    }

    function bindTarget(bind): string {
        return bind.action || bind.other ? `hl.dsp.global(${Hypr.lua(bind.other || `aether:${bind.action}`)})` : `hl.dsp.exec_cmd(${Hypr.lua(bind.command)})`;
    }

    // ----- rules for the windows of an app -----

    function ruleFor(app: string): var {
        return rules.find(r => r.app === app && !r.title) ?? null;
    }

    /** Remembers something about all windows of an app: setRule("foot", { float: true }). */
    function setRule(app: string, effects): void {
        const old = ruleFor(app);
        const rule = Object.assign({ app }, old, effects);
        for (const key of Object.keys(rule))
            if (rule[key] === undefined || rule[key] === null)
                delete rule[key];
        const others = rules.filter(r => r !== old);
        changeNow("rules", Object.keys(rule).length > 1 ? [...others, rule] : others);
    }

    // ----- files -----

    FileView {
        id: file
        path: `${Paths.config}/hyprland.json`
        printErrors: false
        blockWrites: true       // an option that changes while it is being written would be lost
        // Before anyone changes a value, or the others would be lost
        Component.onCompleted: waitForJob()
        adapter: JsonAdapter {
            id: store
            property var options: ({})
            property var monitors: ({})
            property var devices: ({})
            property var rules: []
            property var workspaces: ({})
            property var binds: []
            property var unbinds: []
            property var autostart: []
            property var environment: ({})
            property string animations: ""
        }
    }

    FileView {
        id: script
        path: `${Paths.config}/hyprland.lua`
        blockWrites: true       // Hyprland reads it right after that
        printErrors: false
    }
}

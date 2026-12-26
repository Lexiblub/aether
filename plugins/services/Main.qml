import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.utils

/** Asks systemd while the panel is open. Nothing runs in between. */
Scope {
    id: root

    property var list: []               // { id, unit, user, about, state, start }, state: failed | running | done | off, start: enabled, disabled, static...
    property string filter: ""
    property string view: "running"
    property string working: ""         // the one that is being changed
    property bool known: false
    readonly property bool shown: Visibilities.current === "services"
    readonly property int failed: list.filter(s => s.state === "failed").length

    readonly property var visibleOnes: {
        const words = filter.toLowerCase().split(/\s+/).filter(w => w);
        return list.filter(s => (words.length || view === "all" || (view === "failed" ? s.state === "failed" : s.state === "running" || s.state === "failed"))
            && words.every(w => s.unit.toLowerCase().includes(w) || s.about.toLowerCase().includes(w)));
    }

    onShownChanged: {
        if (!shown)
            return;
        filter = Visibilities.arg;
        view = "running";
        look();
    }

    function look(): void {
        if (!looker.running)
            looker.running = true;
    }
    Process {
        id: looker
        command: ["sh", "-c", `
            for who in system user; do
                [ $who = user ] && set -- --user || set --
                systemctl "$@" list-units --type=service --all --no-pager --output=json || echo '[]'
                systemctl "$@" list-unit-files --type=service --no-pager --output=json || echo '[]'
            done 2>/dev/null`]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.split("\n").filter(l => l.startsWith("["));
                const all = [];
                for (const [user, units, files] of [[false, parts[0], parts[1]], [true, parts[2], parts[3]]]) {
                    const start = {};
                    for (const f of JSON.parse(files ?? "[]"))
                        start[f.unit_file] = f.state;
                    const seen = new Set();
                    for (const u of JSON.parse(units ?? "[]")) {
                        seen.add(u.unit);
                        if (u.load !== "loaded")
                            continue;
                        all.push({ id: `${user} ${u.unit}`, unit: u.unit, user, about: u.description ?? "", start: start[u.unit] ?? start[u.unit.replace(/@.*\./, "@.")] ?? "",
                            state: u.active === "failed" ? "failed" : u.active === "active" || u.active === "activating" || u.active === "reloading" ? u.sub === "exited" ? "done" : "running" : "off" });
                    }
                    for (const name in start)
                        if (!seen.has(name) && !name.includes("@.") && ["enabled", "disabled"].includes(start[name]))
                            all.push({ id: `${user} ${name}`, unit: name, user, about: "", start: start[name], state: "off" });
                }
                const order = s => ["failed", "running", "done", "off"].indexOf(s.state);
                root.list = all.sort((a, b) => order(a) - order(b) || a.unit.localeCompare(b.unit));
                root.known = true;
            }
        }
    }

    // Without these the desktop ends at once, or you could not even log out any more
    function vital(s: var): bool {
        return /^(dbus|systemd-(?!resolved|timesyncd|networkd|oomd|homed)|user@|user-runtime|polkit|getty@|greetd|sddm|gdm|lightdm|ly\b|display-manager)/.test(s.unit);
    }
    function shortName(s: var): string {
        return s.unit.replace(/\.service$/, "");
    }

    function run(verb: string, s: var): void {
        if (worker.running)
            return;
        working = s.id;
        worker.unit = s;
        const lasting = ["enable", "disable"].includes(verb), what = ["systemctl", ...(s.user ? ["--user"] : []), verb, "--", s.unit];
        worker.command = s.user ? what : [`${Paths.scripts}/as-admin.sh`, `org.freedesktop.systemd1.manage-unit${lasting ? "-files" : "s"}`, ...what];
        if (!s.user)
            Auth.explain(({ start: "Aether starts the service %.", stop: "Aether stops the service %.", restart: "Aether starts the service % again.",
                enable: "Aether lets the service % start with the laptop.", disable: "Aether no longer lets the service % start with the laptop." })[verb].replace("%", () => shortName(s)));
        worker.running = true;
    }
    Process {
        id: worker
        property var unit
        stderr: StdioCollector {
            id: trouble
        }
        onExited: code => {
            root.working = "";
            if (code !== 0 && code !== 126 && code !== 127)     // these two: you said no
                Quickshell.execDetached(["notify-send", "--app-name=Services", "--icon=dialog-error", "--", `${root.shortName(unit)} did not do that`, trouble.text.trim().split("\n")[0].slice(0, 300)]);
            root.look();
        }
    }

    function choices(s: var): var {
        const on = s.state === "running" || s.state === "done";
        return [
            ...(!on ? [{ name: "Start", symbol: "play_arrow", run: () => run("start", s) }]
                : vital(s) ? []
                : [{ name: "Restart", symbol: "restart_alt", run: () => run("restart", s) }, { name: "Stop", symbol: "stop", run: () => run("stop", s) }]),
            ...(["enabled", "disabled"].includes(s.start) && !vital(s) ? [{ name: "Starts with the laptop", symbol: "power_settings_new", checked: s.start === "enabled", run: () => run(s.start === "enabled" ? "disable" : "enable", s) }] : []),
            { line: true, name: "What it said", symbol: "article", run: () => Apps.terminal(["journalctl", ...(s.user ? ["--user"] : []), "--pager-end", `--unit=${s.unit}`], false) },
            { name: "Its settings", symbol: "description", run: () => Apps.terminal(["systemctl", ...(s.user ? ["--user"] : []), "cat", "--", s.unit], false) },
            { name: "Copy its name", symbol: "content_copy", run: () => Apps.copy(s.unit) }
        ];
    }

    readonly property var actions: [
        { id: "services", name: "System services", desc: "What works in the background", symbol: "manufacturing", words: "systemd systemctl daemon failed units", run: arg => Visibilities.toggle("services", arg) }
    ]
    function results(text: string): var {
        const words = text.match(/^(?:services?|systemctl)\s+(\S.*)$/i);
        return words ? [{ name: `Services: ${words[1]}`, desc: "Start, stop, or see what it said", symbol: "manufacturing", run: () => Visibilities.open("services", words[1]) }] : [];
    }

    LazyLoader {
        active: root.shown
        ServicesPanel {
            main: root
        }
    }
}

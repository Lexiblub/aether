import Quickshell
import Quickshell.Io
import QtQuick
import qs.services

/** Asks containers.sh when the launcher or the panel opens. Only the panel wakes up Docker and libvirt. */
Scope {
    id: root

    property var list: []               // { kind, id, name, on, image, status, ports }
    property bool refused: false        // Docker is there, but you may not use it
    property string working: ""         // the id of the one that starts or stops
    property string problem: ""
    readonly property int running: list.filter(c => c.on).length
    readonly property bool shown: Visibilities.current === "containers"

    function look(quiet: bool): void {
        looker.command = [Plugins.path("containers", "containers.sh"), "list", ...(quiet ? ["quiet"] : [])];
        looker.running = true;
    }

    Connections {
        target: Visibilities
        function onLauncherChanged(): void {
            if (Visibilities.launcher)
                root.look(true);
        }
    }
    Timer {
        running: root.shown
        interval: 4000
        repeat: true
        triggeredOnStart: true
        onTriggered: root.look(false)
    }

    Process {
        id: looker
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n").filter(l => l).map(l => l.split("\t"));
                const asleep = lines.filter(l => l[0] === "asleep").map(l => l[1]);
                root.list = lines.filter(l => l[0] !== "asleep").map(([kind, id, name, on, image, status, ports]) => ({ kind, id, name, on: on === "on", image, status, ports }))
                    .concat(root.list.filter(c => asleep.some(a => c.kind.includes(a))).map(c => Object.assign({}, c, { on: false, status: "" })))
                    .sort((a, b) => b.on - a.on || a.name.localeCompare(b.name));
            }
        }
        onExited: code => root.refused = code === 5
    }

    function run(what: string, one: var): void {
        if (what === "logs" || what === "shell") {
            const command = [Plugins.path("containers", "containers.sh"), what, one.kind, one.id, one.name];
            if (one.kind.startsWith("vm-"))
                Quickshell.execDetached(command);
            else
                Apps.terminal(command, what === "logs");
            return;
        }
        problem = "";
        working = one.id;
        worker.name = one.name;
        worker.command = [Plugins.path("containers", "containers.sh"), what, one.kind, one.id];
        worker.running = true;
    }

    Process {
        id: worker
        property string name: ""
        stderr: StdioCollector {
            id: said
        }
        onExited: code => {
            root.working = "";
            if (code !== 0) {
                root.problem = said.text.trim().split("\n").pop() || "It did not work";
                Indicator.say("deployed_code_alert", `${name}: ${root.problem}`);
            }
            root.look(false);
        }
    }

    function about(one: var): string {
        const what = ({ podman: "Podman", docker: "Docker", "distrobox-podman": "Distrobox", "distrobox-docker": "Distrobox" })[one.kind] ?? "Virtual machine";
        return [what, one.kind.startsWith("vm-") ? one.on ? "running" : "off" : one.status, one.kind.startsWith("vm-") ? "" : one.image.replace(/^(docker\.io\/)?(library\/)?/, "")].filter(t => t).join("  ·  ");
    }
    function symbol(one: var): string {
        return one.kind.startsWith("vm-") ? "desktop_windows" : one.kind.startsWith("distrobox") ? "terminal" : "deployed_code";
    }
    /** What can be done with one: [{ name, symbol, run }]. The first is what a click does. */
    function choices(one: var): var {
        const vm = one.kind.startsWith("vm-");
        const start = { name: "Start", symbol: "play_arrow", run: () => run("start", one) };
        const enter = { name: vm ? "Show its screen" : "Open a shell in it", symbol: vm ? "desktop_windows" : "terminal", run: () => run("shell", one) };
        return one.on ? [enter, { name: vm ? "Shut down" : "Stop", symbol: "stop", run: () => run("stop", one) }, { name: "Restart", symbol: "restart_alt", run: () => run("restart", one) }, ...(vm ? [] : [{ name: "What it says", symbol: "article", run: () => run("logs", one) }])]
            : one.kind.startsWith("distrobox") ? [enter, { name: "What it says", symbol: "article", run: () => run("logs", one) }]
            : [start, ...(vm ? [] : [{ name: "What it said", symbol: "article", run: () => run("logs", one) }])];
    }

    function result(one: var, score: real): var {
        return { key: `container:${one.name}`, name: one.name, desc: about(one), symbol: symbol(one), score, run: () => choices(one)[0].run(), more: () => choices(one).slice(1) };
    }
    function results(text: string): var {
        if (/^(containers?|docker|podman|vms?)$/i.test(text))
            return list.map((c, i) => result(c, -i));
        if (text.length < 2)
            return [];
        return Plugins.rank(text, list, c => [c.name]).filter(r => r.score > 480).slice(0, 5).map(r => result(r.item, r.score - 30));
    }

    readonly property var actions: [
        { id: "containers", name: "Containers and virtual machines", desc: "Start and stop them, and see what they say", symbol: "deployed_code", words: "docker podman distrobox libvirt vm qemu kvm", run: () => Visibilities.toggle("containers", "") }
    ]
    readonly property var tiles: [
        { id: "containers", name: "Containers", icon: () => "deployed_code", sub: () => list.length ? `${running} of ${list.length} running` : "None", on: () => running > 0, run: () => Visibilities.open("containers", "") }
    ]

    LazyLoader {
        active: root.shown
        ContainersPanel {
            main: root
        }
    }
}

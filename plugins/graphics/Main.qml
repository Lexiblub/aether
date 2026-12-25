import Quickshell
import Quickshell.Io
import QtQuick
import qs.services

/** Shows and changes which graphics card works. graphics.sh does it, and nothing runs while nobody looks. */
Scope {
    id: root

    property string mode: ""            // as the program calls it
    property var modes: []
    property string next: ""            // after a restart
    property bool missing: false

    function nameOf(mode: string): string {
        return ({ integrated: "Only the economical one", hybrid: "Both, as needed", nvidia: "Always the strong one", discrete: "Always the strong one", nvidianomodeset: "Both, without its screens", vfio: "The strong one for virtual machines", asusegpu: "The one in the box outside", asusmuxdgpu: "Always the strong one", compute: "The strong one only calculates" })[mode.toLowerCase()] ?? mode;
    }
    function symbol(mode: string): string {
        return /^integrated$/i.test(mode) ? "eco" : /hybrid/i.test(mode) ? "balance" : "bolt";
    }

    readonly property bool asked: Visibilities.controlcenter || Visibilities.launcher
    onAskedChanged: if (asked && !missing)
        looker.running = true
    Component.onCompleted: looker.running = true
    Process {
        id: looker
        command: [Plugins.path("graphics", "graphics.sh"), "look"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n").map(l => l.trim()).filter(l => l);
                root.mode = lines[0] ?? "";
                root.modes = lines.slice(1).filter(l => !l.startsWith("next "));
                root.next = lines.find(l => l.startsWith("next "))?.slice(5) ?? "";
            }
        }
        onExited: code => root.missing = code === 127
    }

    function set(mode: string): void {
        Auth.explain("Aether changes which graphics card works.");
        worker.mode = mode;
        worker.command = [Plugins.path("graphics", "graphics.sh"), "set", mode];
        worker.running = true;
    }
    Process {
        id: worker
        property string mode
        stdout: StdioCollector {
            id: needs
        }
        onExited: code => {
            looker.running = true;
            if (code !== 0)
                return Indicator.say("error", "The graphics card stays as it is");
            const how = needs.text.trim();
            if (!how)
                return Indicator.say(root.symbol(mode), root.nameOf(mode));
            Quickshell.execDetached(["notify-send", "--app-name=Graphics card", "--icon=video-display", "--", root.nameOf(mode), how === "logout" ? "Log out and in again, then it works like that." : "Restart the laptop, then it works like that."]);
        }
    }

    readonly property var choices: modes.map(m => ({ name: nameOf(m), symbol: symbol(m), mode: m }))
    readonly property var actions: choices.map(c => ({
        id: `graphics-${c.mode.toLowerCase()}`, name: `Graphics card: ${c.name.toLowerCase()}`, desc: c.mode === mode ? "That is how it is now" : c.mode === next ? "After a restart" : c.mode, symbol: c.symbol, words: "gpu nvidia amd hybrid integrated optimus", run: () => set(c.mode)
    }))
    readonly property var tiles: [
        { id: "graphics", name: "Graphics card", icon: () => symbol(mode), sub: () => missing ? "Needs supergfxctl" : next ? `Next: ${nameOf(next).toLowerCase()}` : nameOf(mode), on: () => mode !== "" && !/^integrated$/i.test(mode),
            run: () => Visibilities.open("launcher", "Graphics card: ") }
    ]
}

import Quickshell
import Quickshell.Io
import QtQuick
import qs.services

/** Shows what hyprpm has. Everything that changes something runs in a terminal, because it builds programs and asks for the password. */
Scope {
    id: root

    property var list: []               // { name, from, on, broken }
    property bool known: false
    property bool missing: false

    // Hyprland does not load them by itself after a login
    Component.onCompleted: loader.running = true
    Process {
        id: loader
        command: ["sh", "-c", 'command -v hyprpm >/dev/null || exit; hyprctl plugin list 2>/dev/null | grep -q "^Plugin " || hyprpm reload --notify >/dev/null 2>&1']
    }

    function look(): void {
        looker.running = true;
    }
    Process {
        id: looker
        command: ["sh", "-c", 'command -v hyprpm >/dev/null || exit 127; NO_COLOR=1 hyprpm list']
        stdout: StdioCollector {
            id: said
        }
        onExited: code => {
            root.missing = code === 127;
            const all = [];
            let from = "";
            for (const line of said.text.replace(/\u001b\[[0-9;]*m/g, "").split("\n")) {
                const m = line.match(/(Repository|Plugin) (\S+)|enabled: (true|false)|(failed)/);
                if (m?.[1] === "Repository")
                    from = m[2].replace(/:$/, "");
                else if (m?.[1])
                    all.push({ name: m[2], from, on: false, broken: false });
                else if (m && all.length)
                    Object.assign(all[all.length - 1], m[4] ? { broken: true } : { on: m[3] === "true" });
            }
            root.list = all;
            root.known = true;
        }
    }

    function run(...args): void {
        Visibilities.close("hyprpm");
        Apps.terminal(["sh", "-c", 'hyprpm "$@" && hyprpm reload', "sh", ...args], true);
    }

    readonly property var actions: [
        { id: "hyprPlugins", name: "Plugins of Hyprland", symbol: "extension", words: "hyprpm hyprbars hyprexpo", run: () => Visibilities.toggle("hyprpm", "") }
    ]
    LazyLoader {
        active: Visibilities.current === "hyprpm"
        PluginsPanel {
            main: root
        }
    }
}

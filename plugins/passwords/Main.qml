import Quickshell
import Quickshell.Io
import QtQuick
import qs.services

/** Only the names of the passwords come into the shell, never a password. */
Scope {
    id: root

    property var list: []               // { store, name, user }
    property string problem: ""
    readonly property var memory: ({ asked: false })        // a plain object: results() may change it
    readonly property bool open: Visibilities.launcher

    onOpenChanged: {
        // Forgotten as soon as the launcher is gone
        memory.asked = false;
        list = [];
    }

    Process {
        id: reader
        command: ["bash", Plugins.path("passwords", "passwords.sh"), "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.list = text.split("\n").filter(l => l).map(l => l.split("\t")).map(f => ({ store: f[0], name: f[1], user: f[2] ?? "", shown: f[0] === "op" ? f[1].replace(/#[^#]*$/, "") : f[1] }));
                root.problem = root.list.length ? "" : "No passwords found. This needs pass, gopass, rbw for Bitwarden, or op for 1Password";
            }
        }
    }

    function get(how: string, p: var, what: string): void {
        Quickshell.execDetached(["bash", Plugins.path("passwords", "passwords.sh"), how, p.store, p.name, p.user, what]);
    }

    readonly property var actions: [
        { id: "passwords", name: "Passwords", desc: "Copy one from pass, Bitwarden or 1Password", symbol: "password", words: "login secret bitwarden keepass 1password gopass", run: () => Visibilities.open("launcher", "pw ") }
    ]

    function results(text: string): var {
        const words = text.match(/^pw\b\s*(.*)$/i);
        if (!words)
            return [];
        if (!memory.asked) {
            memory.asked = true;
            Qt.callLater(() => reader.running = true);
        }
        if (!list.length)
            return [{ name: problem || "One moment…", symbol: "password", alone: true, stay: true, run: () => {} }];
        const found = words[1] ? Plugins.rank(words[1], list, p => [p.shown.split("/").pop(), p.shown, p.user]).map(r => r.item) : list;
        if (!found.length)
            return [{ name: "No password is called that", symbol: "password", alone: true, stay: true, run: () => {} }];
        return found.slice(0, 40).map(p => ({
            name: p.shown.split("/").pop(), desc: p.user || p.shown, symbol: "password", alone: true, run: () => get("copy", p, "password"),
            more: () => [
                { name: "Type it", desc: "Into the window behind the launcher", symbol: "keyboard", later: true, run: () => get("type", p, "password") },
                { name: "Copy the user name", symbol: "person", run: () => get("copy", p, "user") },
                { name: "Copy the one-time code", desc: "If there is one", symbol: "pin", run: () => get("copy", p, "code") }
            ]
        }));
    }
}

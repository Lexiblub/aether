pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/** Notes: plain text files in a folder of yours. */
Singleton {
    id: root

    property list<var> list: []         // { name, title, at }, the newest first
    property string current: ""         // the name of the open one
    property string text: ""
    property bool changed: false
    property string before: ""          // what stood in the file when it was opened

    readonly property string folder: Paths.expandHome(Config.notes.folder)

    function refresh(): void {
        lister.running = true;
    }

    function open(name: string): void {
        save();
        current = name;
        before = text = file.now() ?? "";
    }

    function create(): void {
        save();
        const d = new Date();
        const two = n => String(n).padStart(2, "0");
        const name = `${d.getFullYear()}-${two(d.getMonth() + 1)}-${two(d.getDate())} ${two(d.getHours())}.${two(d.getMinutes())}.${two(d.getSeconds())}.md`;
        list = [{ name, title: "New note", at: Date.now() / 1000 }, ...list];
        current = name;
        before = text = "";
    }

    /** What you type is saved a moment after you stop. */
    function edit(next: string): void {
        if (next === text)
            return;
        text = next;
        changed = true;
        pause.restart();
    }

    function save(): void {
        pause.stop();
        if (!changed || !current)
            return;
        changed = false;
        // Changed by another app in the meantime: keep that version, too
        const there = file.now();
        if (there && there !== before && there !== text) {
            other.path = `${folder}/${current.replace(/(\.\w+)$/, " (other version)$1")}`;
            other.setText(there);
        }
        file.setText(text);
        before = text;
        list = [{ name: current, title: titleOf(text), at: Date.now() / 1000 }, ...list.filter(n => n.name !== current)];
    }

    /** Into the trash, not gone. */
    function remove(name: string): void {
        if (name === current) {
            changed = false;
            current = "";
            text = "";
        }
        list = list.filter(n => n.name !== name);
        Quickshell.execDetached(["sh", "-c", 'gio trash -- "$1" 2>/dev/null || { mkdir -p "$2" && mv -- "$1" "$2/"; }', "sh", `${folder}/${name}`, `${Paths.home}/.local/share/Trash/files`]);
    }

    function titleOf(text: string): string {
        return (text.split("\n").find(l => l.trim()) ?? "").replace(/^[#\s>*-]+/, "").slice(0, 80) || "Empty note";
    }

    Timer {
        id: pause
        interval: 800
        onTriggered: root.save()
    }

    SafeFile {
        id: file
        path: root.current ? `${root.folder}/${root.current}` : ""
    }

    SafeFile {
        id: other
    }

    Process {
        id: lister
        command: ["sh", "-c", `
            mkdir -p "$1" && cd "$1" || exit
            find . -maxdepth 1 -type f \\( -name '*.md' -o -name '*.txt' \\) -printf '%T@\\t%f\\n' | sort -rn | head -200 |
                while IFS="$(printf '\\t')" read -r at name; do
                    printf '%s\\t%s\\t%s\\n' "$at" "$name" "$(grep -m1 '[^[:space:]]' -- "$name" | tr '\\t' ' ' | cut -c1-120)"
                done`, "sh", root.folder]
        stdout: StdioCollector {
            onStreamFinished: {
                root.list = text.split("\n").filter(l => l).map(l => {
                    const f = l.split("\t");
                    return { at: parseFloat(f[0]), name: f[1], title: root.titleOf(f[2] ?? "") };
                });
                if (root.current && !root.list.some(n => n.name === root.current))
                    root.current = "";
                if (!root.current && root.list.length)
                    root.open(root.list[0].name);
            }
        }
    }
}

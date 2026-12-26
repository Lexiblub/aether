import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.utils

/** Starts when you stop typing for a moment, and stops when the launcher closes. */
Scope {
    id: root

    property string wanted: ""
    property string answered: ""
    property var found: []              // { path, line, text }
    property bool missing: false
    readonly property bool open: Visibilities.launcher
    onOpenChanged: {
        if (open)
            return;
        pause.stop();
        finder.running = false;
        wanted = answered = "";
        found = [];
    }

    function ask(text: string): void {
        if (text === wanted || !open)
            return;
        wanted = text;
        pause.restart();
    }
    Timer {
        id: pause
        interval: 350
        onTriggered: {
            finder.running = false;
            root.found = [];
            finder.words = root.wanted;
            finder.running = true;
        }
    }
    Process {
        id: finder
        property string words
        property var rows: []
        // The newest files first would need all of them, so it is the first 40 that it meets
        command: ["sh", "-c", `
            tool=rg; command -v rga >/dev/null && tool=rga
            command -v $tool >/dev/null || exit 127
            timeout 20 nice $tool --no-config --fixed-strings --ignore-case --max-count 1 --max-filesize 5M --max-columns 200 --max-columns-preview --no-heading --with-filename --line-number --no-messages --color never --null --glob '!node_modules' -- "$1" "$2" | head -n 40`, "sh", words, Paths.home]
        onStarted: rows = []
        stdout: SplitParser {
            onRead: line => {
                const at = line.indexOf("\u0000"), rest = line.slice(at + 1), colon = rest.indexOf(":");
                if (at > 0)
                    finder.rows.push({ path: line.slice(0, at), line: parseInt(rest) || 1, text: rest.slice(colon + 1).trim().slice(0, 160) });
            }
        }
        onExited: code => {
            if (words !== root.wanted)
                return;
            root.missing = code === 127;
            root.found = rows;
            root.answered = words;
        }
    }

    function results(text: string): var {
        const said = text.match(/^in\s+(\S.{2,})$/i);
        if (!said)
            return [];
        const words = said[1].trim();
        if (words !== wanted)
            Qt.callLater(() => ask(words));
        const only = (name, desc) => [{ name, desc, symbol: "find_in_page", alone: true, stay: true, run: () => {} }];
        if (words !== answered)
            return only("Searching…", `Files with "${words}" in them`);
        if (missing)
            return only("This needs ripgrep", "Install ripgrep, or ripgrep-all, which also reads PDFs");
        if (!found.length)
            return only("Nothing found", `No file in your home folder has "${words}" in it`);
        return found.map(f => ({
            name: f.path.split("/").pop(), desc: f.text, symbol: "find_in_page", alone: true, look: f.path, run: () => Apps.openWith(f.path),
            more: () => [
                { name: "Open its folder", desc: Paths.shortenHome(f.path.replace(/\/[^\/]+$/, "")), symbol: "folder_open", run: () => Capture.showInFolder(f.path) },
                { name: "Copy the line", symbol: "content_copy", run: () => Apps.copy(f.text) },
                { name: "Copy its path", symbol: "content_copy", run: () => Apps.copy(f.path) }
            ]
        }));
    }

    readonly property var actions: [
        { id: "searchInside", name: "Search inside files", desc: "Which file has this text in it?", symbol: "find_in_page", words: "grep ripgrep content text", run: () => Visibilities.open("launcher", "in ") }
    ]
}

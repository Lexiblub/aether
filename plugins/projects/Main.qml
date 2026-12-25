import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.utils

/** Reads them when the launcher opens, but not more often than every five minutes. */
Scope {
    id: root

    property var list: []               // { name, editor, command, address, path }
    property real readAt: 0
    readonly property bool asked: Visibilities.launcher
    readonly property var folders: Plugins.option("projects", "folders", ["~/Projects", "~/projects", "~/Code", "~/code", "~/dev", "~/src", "~/git", "~/repos", "~/workspace", "~/Documents/GitHub"])
    readonly property string editor: Plugins.option("projects", "editor", "")

    onFoldersChanged: readAt = 0
    onAskedChanged: {
        if (!asked || Date.now() - readAt < 300000)
            return;
        readAt = Date.now();
        reader.running = true;
    }

    Process {
        id: reader
        command: ["bash", Plugins.path("projects", "projects.sh"), ...root.folders]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = {};
                for (const line of text.split("\n")) {
                    const [editor, command, address] = line.split("\t");
                    if (!address)
                        continue;
                    const path = root.plain(address);
                    if (!all[path])
                        all[path] = { name: path.replace(/\/$/, "").split("/").pop().replace(/\.code-workspace$/, ""), editor, command, address, path };
                }
                root.list = Object.values(all);
            }
        }
    }

    function plain(address: string): string {
        return address[0] === "/" ? address : decodeURIComponent(address);
    }

    function open(project: var): void {
        const command = editor || project.command;
        if (/^vscode-remote:/.test(project.address))            // on another computer
            return Quickshell.execDetached([project.command, "--folder-uri", project.address]);
        if (command)
            return Quickshell.execDetached([...command.split(" "), project.path]);
        // A folder with git that no editor knows: the one that knows the latest project, or a terminal
        const other = list.find(p => p.command)?.command;
        if (other)
            Quickshell.execDetached([other, project.path]);
        else
            Apps.terminalIn(project.path);
    }

    function result(project: var, score: real): var {
        const far = /^vscode-remote:/.test(project.address);
        return {
            key: `project:${project.path}`, name: project.name, symbol: "folder_code", score, run: () => open(project),
            desc: far ? `${project.editor}  ·  ${plain(project.address.split("/")[2] ?? "").replace("+", " ")}` : [project.path.replace(Paths.home, "~"), project.editor].filter(t => t).join("  ·  "),
            more: () => far ? [] : [
                { name: "Open a terminal there", symbol: "terminal", run: () => Apps.terminalIn(project.path) },
                { name: "Open the folder", symbol: "folder_open", run: () => Apps.openWith(project.path) },
                { name: "Copy the path", symbol: "content_copy", run: () => Apps.copy(project.path) }
            ]
        };
    }

    function results(text: string): var {
        if (/^projects?$/i.test(text))
            return list.slice(0, 40).map((p, i) => result(p, -i));
        if (text.length < 2)
            return [];
        return Plugins.rank(text, list, p => [p.name]).filter(r => r.score > 480).slice(0, 6).map(r => result(r.item, r.score));
    }
}

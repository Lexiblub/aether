pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config

/**
 * Clipboard history via cliphist. The watcher (systemd user service) already
 * filtered out password-manager entries before anything reaches the db.
 */
Singleton {
    id: root

    property list<var> entries: []   // { line, preview, isImage }

    function refresh(): void {
        listProc.running = true;
    }

    function copy(line: string): void {
        act(line, "cliphist decode | wl-copy");
    }

    function remove(line: string): void {
        act(line, "cliphist delete");
        entries = entries.filter(e => e.line !== line);
    }

    function wipe(): void {
        Quickshell.execDetached(["cliphist", "wipe"]);
        entries = [];
    }

    /** Pipe an entry into a cliphist pipeline via stdin — never argv (ps-visible). */
    function act(line: string, pipeline: string): void {
        actionProc.command = ["sh", "-c", `cat | ${pipeline}`];
        actionProc.running = true;
        actionProc.write(line + "\n");
        actionProc.stdinEnabled = false; // close stdin -> EOF so the pipeline runs
    }

    Process {
        id: actionProc
        stdinEnabled: true
        onExited: actionProc.stdinEnabled = true
    }

    Process {
        id: listProc
        command: ["sh", "-c", `cliphist list | head -n ${Config.clipboard.maxItems}`]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const line of text.split("\n")) {
                    if (!line)
                        continue;
                    const tab = line.indexOf("\t");
                    const preview = tab >= 0 ? line.slice(tab + 1) : line;
                    out.push({
                        line,
                        preview: preview.trim(),
                        isImage: /\[\[\s*binary data .* (png|jpg|jpeg|bmp|webp)/i.test(preview)
                    });
                }
                root.entries = out;
            }
        }
    }
}

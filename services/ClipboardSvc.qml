pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/**
 * Clipboard history via cliphist. The watcher (systemd user service) already
 * filtered out password-manager entries before anything reaches the db.
 */
Singleton {
    id: root

    property list<var> recent: []   // { line, preview, isImage, pinned }
    readonly property list<var> entries: [
        ...memory.pinned.map(text => ({ line: "", text, preview: text.trim(), isImage: false, pinned: true })),
        ...recent
    ]

    function refresh(): void {
        listProc.running = true;
    }

    /** Puts an entry back into the clipboard. With 'insert' it is also pasted. */
    function copy(entry, insert: bool): void {
        if (entry.pinned) {
            insert ? Apps.insert(entry.text) : Apps.copy(entry.text);
            return;
        }
        act(entry.line, "cliphist decode | wl-copy", () => {
            if (insert)
                Apps.paste();
        });
    }

    function remove(entry): void {
        if (entry.pinned) {
            memory.pinned = memory.pinned.filter(t => t !== entry.text);
            return;
        }
        act(entry.line, "cliphist delete", null);
        recent = recent.filter(e => e.line !== entry.line);
    }

    /** Keeps a text at the top, also after a restart and after wiping the history. */
    function pin(entry): void {
        act(entry.line, "cliphist decode", text => {
            if (text && !memory.pinned.includes(text))
                memory.pinned = [text, ...memory.pinned];
        });
    }

    function wipe(): void {
        Quickshell.execDetached(["cliphist", "wipe"]);
        recent = [];
    }

    /** Pipe an entry into a cliphist pipeline via stdin — never argv (ps-visible). */
    function act(line: string, pipeline: string, done): void {
        action.createObject(root, { line, pipeline, done });
    }

    Component {
        id: action

        Process {
            id: job
            property string line
            property string pipeline
            property var done
            running: true
            command: ["sh", "-c", pipeline]
            stdinEnabled: true
            onStarted: {
                write(line + "\n");
                stdinEnabled = false; // close stdin -> EOF so the pipeline runs
            }
            stdout: StdioCollector {
                id: output
            }
            onExited: {
                if (done)
                    done(output.text);
                destroy();
            }
        }
    }

    FileView {
        path: `${Paths.state}/clipboard.json`
        printErrors: false
        onAdapterUpdated: writeAdapter()
        Component.onCompleted: waitForJob()     // before anyone changes a value

        adapter: JsonAdapter {
            id: memory
            property list<string> pinned: []
        }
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
                        id: parseInt(line) || 0,
                        preview: preview.trim(),
                        isImage: /\[\[\s*binary data .* (png|jpg|jpeg|bmp|webp)/i.test(preview),
                        pinned: false
                    });
                }
                root.recent = out;
            }
        }
    }
}

pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import qs.utils

/** Remembers which apps are open, and on which workspace, and opens them again after the next login. */
Singleton {
    id: root

    // Browsers and such open their windows again themselves
    readonly property var once: /firefox|chrom|brave|vivaldi|opera|zen|librewolf|floorp|thunderbird|code|codium|zed|jetbrains|idea|steam|discord|vesktop|telegram|signal|spotify/i

    Connections {
        target: Hyprland
        enabled: root.ready
        function onRawEvent(event): void {
            if (["openwindow", "closewindow", "movewindowv2"].includes(event.name))
                saveSoon.restart();
        }
    }

    Timer {
        // Not while everything closes at the end of the session, which takes less than that
        id: saveSoon
        interval: 12000
        onTriggered: root.save()
    }

    function save(): void {
        Hypr.json("clients", list => {
            const windows = list.filter(w => w.mapped && w.class && w.pid > 0 && !`${w.workspace.name}`.startsWith("special:aether"));
            reader.windows = windows;
            reader.command = [`${Paths.scripts}/session-apps.sh`, ...new Set(windows.map(w => `${w.pid}`))];
            reader.running = true;
        });
    }

    Process {
        id: reader
        property var windows: []
        stdout: StdioCollector {
            onStreamFinished: {
                const started = {};
                for (const line of text.split("\n"))
                    if (line)
                        started[JSON.parse(line).pid] = JSON.parse(line);
                const seen = new Set();
                memory.setText(JSON.stringify(reader.windows.map(w => {
                    const from = started[w.pid];
                    // One process with several windows: an app that has to start only once
                    if (!from || seen.has(w.pid) || root.once.test(w.class) && seen.has(w.class))
                        return null;
                    seen.add(w.pid);
                    seen.add(w.class);
                    const app = Apps.find(w.initialClass || w.class);
                    const terminal = /kitty|foot|alacritty|ghostty|wezterm|konsole|terminal/i.test(w.class);
                    return { command: app && !terminal && app.command.length ? [...app.command] : from.command, folder: from.folder, workspace: w.workspace.name, floating: w.floating, fullscreen: w.fullscreen > 0, at: w.at, size: w.size };
                }).filter(w => w), null, 1));
            }
        }
    }

    // ----- after the login -----

    property bool ready: false

    FileView {
        id: memory
        path: `${Paths.state}/session.json`
        printErrors: false
        blockLoading: true
    }

    FileView {
        // Only after a login, not when the shell restarts. This file is gone when you log out
        id: mark
        path: `${Paths.runtime}/aether-restored-${Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? ""}`
        printErrors: false
        blockLoading: true
    }

    Component.onCompleted: {
        if (!Hypr.available)
            return;
        if (!mark.text()) {
            mark.setText("done\n");
            let windows = [];
            try {
                windows = JSON.parse(memory.text() || "[]");
            } catch (e) {}
            for (const w of windows)
                open(w);
        }
        startLater.start();
    }

    Timer {
        // The first windows have to be back before the list is written again
        id: startLater
        interval: 45000
        onTriggered: root.ready = true
    }

    function open(w): void {
        const quoted = w.command.map(a => `'${`${a}`.replace(/'/g, "'\\''")}'`).join(" ");
        const rules = { workspace: `${/^special:/.test(w.workspace) || /^\d+$/.test(w.workspace) ? w.workspace : `name:${w.workspace}`} silent` };
        if (w.floating)
            Object.assign(rules, { float: true, size: `${w.size[0]} ${w.size[1]}`, move: `${w.at[0]} ${w.at[1]}` });
        Hypr.run(`hl.exec_cmd(${Hypr.lua(`cd '${w.folder.replace(/'/g, "'\\''")}' 2>/dev/null; exec ${quoted}`)}, ${Hypr.lua(rules)})`, null);
    }
}

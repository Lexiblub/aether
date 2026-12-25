pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/** Starts programs, and gets text into the one you are using. */
Singleton {
    id: root

    function find(id: string): var {
        return id ? DesktopEntries.byId(id) ?? DesktopEntries.heuristicLookup(id) : null;
    }

    /** Starts an app, or one of its extra actions such as "New private window". */
    function launch(app, action): void {
        if (!app)
            return;
        const command = (action ?? app).command;
        if (app.runInTerminal)
            terminal(command, false);
        else
            Quickshell.execDetached({ command, workingDirectory: app.workingDirectory || Paths.home });
        Usage.count(`app:${app.id}`);
    }

    /** Runs a command in a terminal. 'hold' leaves the window open when it is done. */
    function terminal(command, hold: bool): void {
        Quickshell.execDetached({
            command: [`${Paths.scripts}/terminal.sh`, ...(hold ? ["--hold"] : []), ...command],
            environment: Config.apps.terminal ? { AETHER_TERMINAL: Config.apps.terminal } : {},
            workingDirectory: Paths.home
        });
    }

    /** Opens a file, a folder or a web address with the program that is set for it. */
    function openWith(target: string): void {
        Quickshell.execDetached(["xdg-open", target]);
    }

    /** Starts the program that is set for a kind of file or address, such as x-scheme-handler/https. */
    function openDefault(kind: string): void {
        asker.command = ["xdg-mime", "query", "default", kind];
        asker.running = true;
    }

    Process {
        id: asker
        stdout: StdioCollector {
            onStreamFinished: {
                const app = root.find(text.trim().replace(/\.desktop$/, ""));
                if (app)
                    root.launch(app, null);
                else
                    Visibilities.open("settings", "apps");      // where you choose one
            }
        }
    }

    function copy(text: string): void {
        copier.createObject(root, { text });
    }

    Component {
        id: copier

        Process {
            property string text
            running: true
            command: ["wl-copy", "--type", "text/plain"]
            stdinEnabled: true
            onStarted: {
                write(text);        // not as an argument: everyone can read those
                stdinEnabled = false;
            }
            onExited: destroy()
        }
    }

    /** Copies text and pastes it into the window that you were using. */
    function insert(text: string): void {
        copy(text);
        paste();
    }

    /** Pastes what is in the clipboard, as if you had pressed the keys for it. */
    function paste(): void {
        if (Config.launcher.insert)
            pasteSoon.restart();
    }

    Timer {
        // The panel has to be gone, and the window to have its focus back
        id: pasteSoon
        interval: 180
        onTriggered: {
            const app = Hyprland.activeToplevel?.wayland?.appId ?? "";
            const mods = /kitty|foot|alacritty|ghostty|wezterm|konsole|terminal|ptyxis|kgx|xterm|console/i.test(app) ? "CTRL SHIFT" : "CTRL";
            if (app)
                Hypr.dispatch(`hl.dsp.send_shortcut({ mods = "${mods}", key = "V", window = "activewindow" })`);
        }
    }
}

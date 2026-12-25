pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/** Fonts, cursors and icons for all apps, not only for the shell. */
Singleton {
    id: root

    property list<string> fonts: []
    property list<string> monoFonts: []
    property list<string> cursors: []
    property list<string> icons: []
    property var now: ({})              // what apps use: "font-name", "cursor-size"...

    function look(): void {
        reader.running = true;
    }

    function set(what: string, value: string): void {
        writer.later([`${Paths.scripts}/app-look.sh`, what, value]);
    }

    function setIcons(theme: string): void {
        Config.appearance.iconTheme = theme;
        set("icons", theme);
    }

    function setCursor(theme: string, size: int): void {
        Config.appearance.cursorTheme = theme;
        Config.appearance.cursorSize = size;
        now = Object.assign({}, now, { "cursor-theme": theme, "cursor-size": `${size}` });
        soon.restart();
    }

    Timer {
        // A slider sends many sizes
        id: soon
        interval: 150
        onTriggered: {
            const theme = Config.appearance.cursorTheme, size = Config.appearance.cursorSize;
            root.useCursor();
            writer.later([`${Paths.scripts}/app-look.sh`, "cursor", theme, `${size}`]);
            // For programs that start from now on, and after the next login
            HyprConf.changeNow("environment", Object.assign({}, HyprConf.environment, { XCURSOR_THEME: theme, HYPRCURSOR_THEME: theme, XCURSOR_SIZE: `${size}`, HYPRCURSOR_SIZE: `${size}` }));
        }
    }

    /** Hyprland forgets it when the session ends. */
    function useCursor(): void {
        if (Config.appearance.cursorTheme)
            Hypr.request(`setcursor ${Config.appearance.cursorTheme} ${Config.appearance.cursorSize}`, null);
    }

    Process {
        id: reader
        command: [`${Paths.scripts}/app-look.sh`, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lists = { font: [], mono: [], cursor: [], icons: [] }, now = {};
                for (const line of text.split("\n")) {
                    const f = line.split("\t");
                    if (f[0] === "now")
                        now[f[1]] = f[2] ?? "";
                    else if (lists[f[0]])
                        lists[f[0]].push(f[1]);
                }
                root.fonts = lists.font;
                root.monoFonts = lists.mono;
                root.cursors = lists.cursor;
                root.icons = lists.icons;
                root.now = now;
            }
        }
    }

    Process {
        id: writer
        property var waiting: []
        function later(what): void {
            waiting = [...waiting.filter(w => w[1] !== what[1]), what];
            if (!running)
                next();
        }
        function next(): void {
            if (!waiting.length)
                return root.look();
            command = waiting[0];
            waiting = waiting.slice(1);
            running = true;
        }
        onExited: next()
    }
}

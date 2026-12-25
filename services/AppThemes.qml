pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils
import "../utils/Palette.js" as Palette

/**
 * Gives the colors of the theme to other programs. Only to those that you switch on: it
 * means a line in the config of that program. scripts/app-colors.sh does the work.
 */
Singleton {
    id: root

    readonly property var all: [
        { id: "hyprland", name: "Borders of windows", desc: "Hyprland's own, also around groups" },
        { id: "gtk", name: "GTK apps", desc: "Such as Files. Also tells apps and websites whether it is dark or light. GTK 3 needs the theme adw-gtk3" },
        { id: "qt", name: "Qt and KDE apps", desc: "Through qt6ct, and KDE's own way for Dolphin and its friends" },
        { id: "terminals", name: "Terminals", desc: "kitty, foot, Alacritty and Ghostty. Every one that is open changes at once" },
        { id: "btop", name: "btop", desc: "" },
        { id: "cava", name: "cava", desc: "" },
        { id: "neovim", name: "Neovim", desc: "Adds a color scheme with the name aether" },
        { id: "helix", name: "Helix", desc: "Adds a theme with the name aether" },
        { id: "zathura", name: "zathura", desc: "" },
        { id: "pywal", name: "Programs that know pywal", desc: "Such as Pywalfox for Firefox. Writes the same files as pywal" }
    ]
    property list<string> found: []     // those that are installed

    // One place for all ways to change it: the settings app, the settings file, 'aether set'
    readonly property string wanted: Config.appearance.apps.join(" ")
    property var before: []
    onWantedChanged: {
        const now = wanted.split(" ").filter(a => a), gone = before.filter(a => !now.includes(a));
        before = now;
        for (const id of gone) {
            if (id === "hyprland")
                Hypr.request("reload", null);
            else
                worker.later([`${Paths.scripts}/app-colors.sh`, "remove", id]);
        }
        applySoon.restart();
    }

    function has(id: string): bool {
        return Config.appearance.apps.includes(id);
    }

    function set(id: string, on: bool): void {
        const others = Config.appearance.apps.filter(a => a !== id);
        Config.appearance.apps = on ? [...others, id] : others;
    }

    function look(): void {
        finder.running = true;
    }

    /** Everything that is switched on gets the colors that count now. */
    function apply(): void {
        const names = ["primary", "onPrimary", "primaryContainer", "onPrimaryContainer", "secondary", "onSecondary", "secondaryContainer", "onSecondaryContainer", "tertiary", "onTertiary", "error", "onError",
            "surface", "onSurface", "onSurfaceVariant", "surfaceContainerLow", "surfaceContainer", "surfaceContainerHigh", "surfaceContainerHighest", "outline", "outlineVariant"];
        const roles = {};
        for (const name of names)
            roles[name] = `${Theme[name.replace(/^on(?=[A-Z])/, "over")]}`.slice(0, 7);
        const own = Theme.scheme.terminal;
        const terminal = own.length === 16 ? own : Palette.terminal(roles, Theme.isDark);
        colors.setText([`mode ${Theme.isDark ? "dark" : "light"}`, `wallpaper ${WallpaperSvc.current}`, ...names.map(n => `${n} ${roles[n]}`), ...terminal.map((c, i) => `color${i} ${c}`)].join("\n") + "\n");
        if (has("hyprland"))
            borders();
        const apps = Config.appearance.apps.filter(a => a !== "hyprland");
        const own_ = Config.appearance.templates.filter(t => t.from && t.to);
        if (apps.length || own_.length)
            worker.later([`${Paths.scripts}/app-colors.sh`, "apply", ...apps, "--", ...own_.reduce((all, t) => [...all, t.from, t.to, t.run ?? ""], [])].filter((a, i, list) => i < list.length - 1 || a !== "--"));
    }

    function borders(): void {
        const c = (color, alpha) => `rgba(${`${color}`.slice(-6)}${alpha})`;
        const active = { colors: [c(Theme.primary, "ff"), c(Theme.tertiary, "ff")], angle: 45 }, quiet = c(Theme.outlineVariant, "aa");
        Hypr.run(`hl.config(${Hypr.lua({
            general: { col: { active_border: active, inactive_border: quiet } },
            group: {
                col: { border_active: active, border_inactive: quiet },
                groupbar: { col: { active: c(Theme.primaryContainer, "ff"), inactive: c(Theme.surfaceContainer, "ff") }, text_color: c(Theme.overPrimaryContainer, "ff"), text_color_inactive: c(Theme.overSurfaceVariant, "ff") }
            }
        })})`, null);
    }

    Timer {
        // Until all colors are there
        id: applySoon
        interval: 250
        onTriggered: root.apply()
    }

    Connections {
        target: Theme
        function onChanged(): void {
            if (!Theme.borrowed)
                applySoon.restart();
        }
    }
    Component.onCompleted: applySoon.start()

    Connections {
        target: Hyprland
        enabled: root.has("hyprland")
        function onRawEvent(event): void {
            if (event.name === "configreloaded")
                root.borders();
        }
    }

    FileView {
        id: colors
        path: `${Paths.state}/colors`
        printErrors: false
        blockWrites: true       // the script reads it next
    }

    Process {
        id: worker
        property var waiting: []
        function later(what): void {
            waiting = [...waiting, what];
            if (!running)
                next();
        }
        function next(): void {
            if (!waiting.length)
                return;
            command = waiting[0];
            waiting = waiting.slice(1);
            running = true;
        }
        onExited: next()
        stderr: StdioCollector {
            onStreamFinished: {
                if (text)
                    console.warn("aether: colors for other apps:", text.trim());
            }
        }
    }

    Process {
        id: finder
        command: [`${Paths.scripts}/app-colors.sh`, "found"]
        stdout: StdioCollector {
            onStreamFinished: root.found = ["hyprland", ...text.split("\n").filter(l => l)]
        }
    }
}

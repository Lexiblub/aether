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
        // Reads the list as well, so that whoever shows an app asks again when it is complete
        return id && all.length ? DesktopEntries.byId(id) ?? DesktopEntries.heuristicLookup(id) : null;
    }

    // By name, without the ones that you took out
    property var all: []
    Component.onCompleted: look()

    function look(): void {
        const hidden = [...Config.apps.hidden];
        all = byName([...DesktopEntries.applications.values].filter(a => !a.noDisplay && !hidden.includes(a.id)));
    }

    function byName(apps: var): var {
        return apps.map(app => ({ app, name: app.name.toLowerCase() })).sort((a, b) => a.name.localeCompare(b.name)).map(e => e.app);
    }

    // They come in one by one. Whoever shows them only wants to know when all are there
    Connections {
        target: DesktopEntries
        function onApplicationsChanged(): void {
            Qt.callLater(root.look);
        }
    }
    Connections {
        target: Config.apps
        function onHiddenChanged(): void {
            Qt.callLater(root.look);
        }
    }

    /** The ones from the favorites first, then what you use often, then the rest by name. */
    function byUse(apps: var, often: bool): var {
        const places = {};
        Config.apps.pinned.forEach((id, i) => places[id] = i - 1000);
        return apps.map((app, i) => ({ app, i, place: places[app.id] ?? (often ? -Usage.score(`app:${app.id}`) : 0) }))
            .sort((a, b) => a.place - b.place || a.i - b.i).map(e => e.app);
    }

    /** Starts an app, or one of its extra actions such as "New private window". */
    function launch(app, action): void {
        start(app, action, Config.apps.fast.includes(app?.id ?? ""));
    }

    function start(app, action, fast: bool): void {
        if (!app)
            return;
        const command = (action ?? app).command;
        if (app.runInTerminal)
            terminal(command, false);
        else
            run(command, fast && fastCard ? fastCard.env : {}, app.workingDirectory);
        Usage.count(`app:${app.id}`);
    }

    // What bin/aether sets to save memory is only meant for Aether itself
    readonly property var clean: /^narenas:2,/.test(Quickshell.env("MALLOC_CONF") ?? "") ? ({ MALLOC_CONF: null }) : ({})

    /** Starts a program of yours, in your home folder if you do not name another one. */
    function run(command: var, env: var, folder: string): void {
        Quickshell.execDetached({ command, workingDirectory: folder || Paths.home, environment: Object.assign({}, clean, env) });
    }

    // ----- laptops with two graphics cards -----

    // { name, env } of the one that is not in charge of the screen, or null
    property var fastCard: null

    Process {
        running: true
        // One line for each card: is it the main one, who made it, and its driver
        command: ["sh", "-c", `for c in /sys/class/drm/card[0-9] /sys/class/drm/card[0-9][0-9]; do
            [ -e "$c/device/vendor" ] || continue
            echo "$(cat "$c/device/boot_vga" 2>/dev/null || echo 0) $(cat "$c/device/vendor") $(basename "$(readlink "$c/device/driver")") $(basename "$(readlink -f "$c/device")")"
        done`]
        stdout: StdioCollector {
            onStreamFinished: {
                const cards = text.trim().split("\n").filter(l => l).map(l => l.split(" "));
                const other = cards.length > 1 ? cards.find(c => c[0] !== "1") : null;
                if (!other)
                    return;
                const [, vendor, driver, place] = other;
                const name = ({ "0x10de": "NVIDIA", "0x1002": "AMD", "0x8086": "Intel" })[vendor] ?? "";
                root.fastCard = driver === "nvidia"
                    ? { name, env: { __NV_PRIME_RENDER_OFFLOAD: "1", __VK_LAYER_NV_optimus: "NVIDIA_only", __GLX_VENDOR_LIBRARY_NAME: "nvidia" } }
                    : { name, env: { DRI_PRIME: `pci-${place.replace(/[:.]/g, "_")}` } };
            }
        }
    }

    // ----- where an app comes from -----

    // { "<id>": { kind, name, version, size, from, page } }, those that someone asked for
    property var origins: ({})

    function origin(app): var {
        if (!origins[app.id] && !asking.asked)
            Qt.callLater(() => asking.ask(app.id));
        return origins[app.id] ?? null;
    }

    Process {
        id: asking
        property string asked: ""
        function ask(id: string): void {
            if (asked)
                return;
            asked = id;
            command = [`${Paths.scripts}/app-package.sh`, "about", id];
            running = true;
        }
        stdout: StdioCollector {
            onStreamFinished: {
                const [kind, name, version, size, from, page] = text.replace(/\n$/, "").split("\t");
                const more = Object.assign({}, root.origins);
                more[asking.asked] = { kind: kind ?? "", name: name ?? "", version, size, from, page: page ?? "" };
                asking.asked = "";
                root.origins = more;
            }
        }
    }

    function describeOrigin(o): string {
        if (!o)
            return "Looking where it comes from…";
        const rest = [o.name, o.version].filter(t => t).join(" ");
        return ({
            package: `Package ${rest}, ${o.size}, from ${o.from}`,
            flatpak: `Flatpak ${rest}${o.size ? `, ${o.size}` : ""}`,
            web: "A web page as an app",
            appimage: `${Paths.shortenHome(o.name)}${o.size ? `, ${o.size}` : ""}`,
            own: "Only the entry in the launcher. No package has it"
        })[o.kind] ?? "";
    }

    /** Makes an app of an AppImage. */
    function addAppImage(file: string): void {
        Indicator.say("hourglass_top", "One moment…");
        adder.command = [`${Paths.scripts}/app-package.sh`, "add", file];
        adder.running = true;
    }

    Process {
        id: adder
        stderr: StdioCollector { id: whyNot }
        onExited: code => Indicator.say(code === 0 ? "check" : "error", code === 0 ? "It is in the launcher now" : whyNot.text.trim().replace(/^EE /, ""))
    }

    // ----- what you can do with an app -----

    /** Entries for a menu, which also work as results of the launcher. */
    function menuFor(app): var {
        const { pinned, hidden, fast } = Config.apps, from = origin(app);
        const flip = (list, on) => on ? [...list, app.id] : list.filter(a => a !== app.id);
        return [
            ...app.actions.map(a => ({ name: a.name, app: a.icon || app.icon, run: () => launch(app, a) })),
            ...(fastCard ? [
                { name: `Start with the fast graphics${fastCard.name ? ` (${fastCard.name})` : ""}`, symbol: "speed", line: app.actions.length > 0, run: () => start(app, null, true) },
                { name: fast.includes(app.id) ? "Not always with the fast graphics" : "Always with the fast graphics", desc: "Needs more power", symbol: "bolt", stay: true, run: () => Config.apps.fast = flip(fast, !fast.includes(app.id)) }
            ] : []),
            { name: pinned.includes(app.id) ? "Remove from the favorites" : "Add to the favorites", desc: "First in the launcher, and in the dock", symbol: pinned.includes(app.id) ? "keep_off" : "keep", line: true, stay: true,
                run: () => Config.apps.pinned = flip(pinned, !pinned.includes(app.id)) },
            { name: "Do not show it any more", desc: "The settings of the launcher bring it back", symbol: "visibility_off", stay: true, run: () => Config.apps.hidden = flip(hidden, true) },
            { name: "Copy the command", desc: app.command.join(" "), symbol: "content_copy", run: () => copy(app.command.join(" ")) },
            ...(from?.kind === "package" && from.page ? [{ name: "Its web page", desc: from.page, symbol: "language", run: () => openWith(from.page) }] : []),
            { name: "Remove it from this laptop", desc: describeOrigin(from), symbol: "delete", line: true, later: true, run: () => terminal([`${Paths.scripts}/app-package.sh`, "remove", app.id], true) }
        ];
    }

    /** Runs a command in a terminal. 'hold' leaves the window open when it is done. */
    function terminal(command, hold: bool): void {
        run([`${Paths.scripts}/terminal.sh`, ...(hold ? ["--hold"] : []), ...command], Config.apps.terminal ? { AETHER_TERMINAL: Config.apps.terminal } : {}, "");
    }

    function terminalIn(folder: string): void {
        terminal(["bash", "-c", 'cd "$1" && exec "$SHELL"', "bash", folder], false);
    }

    /** Opens a file, a folder or a web address with the program that is set for it. */
    function openWith(target: string): void {
        run(["xdg-open", target], {}, "");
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
            property bool thenPaste: false
            running: true
            command: ["wl-copy", "--type", "text/plain"]
            stdinEnabled: true
            onStarted: {
                write(text);        // not as an argument: everyone can read those
                stdinEnabled = false;
            }
            onExited: {
                if (thenPaste)
                    root.paste();
                destroy();
            }
        }
    }

    /** Copies text, and when that is done, pastes it into the window that you were using. */
    function insert(text: string): void {
        copier.createObject(root, { text, thenPaste: true });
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

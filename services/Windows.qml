pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.config
import qs.utils

/**
 * The open windows, and what can be done with them. The list is not kept up to date all
 * the time: whoever shows it asks for it with refresh().
 */
Singleton {
    id: root

    // Most recently used first. Plain data from Hyprland, plus 'handle' for a live picture.
    property var clients: []

    readonly property string hiddenPlace: "special:minimized"

    /** The screen in use. */
    readonly property var screen: [...Quickshell.screens].find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0] ?? null

    /** A window covers the whole screen in use. */
    readonly property bool fullscreen: ToplevelManager.activeToplevel?.fullscreen ?? false

    // The window in use, or the last one while a panel has the keyboard
    property string last: ""

    Connections {
        target: Hyprland
        function onActiveToplevelChanged(): void {
            const address = Hyprland.activeToplevel?.address;
            if (address)
                root.last = `0x${address}`;
        }
    }

    function refresh(done): void {
        Hypr.json("clients", list => {
            const handles = {};
            for (const t of Hyprland.toplevels.values)
                handles[t.address] = t;
            clients = list.filter(c => c.mapped).map(c => ({
                address: c.address,
                app: c.class || c.initialClass,
                title: c.title,
                workspace: c.workspace.name,
                workspaceId: c.workspace.id,
                monitor: c.monitor,
                x: c.at[0], y: c.at[1], w: c.size[0], h: c.size[1],
                floating: c.floating,
                pinned: c.pinned,
                fullscreen: c.fullscreen > 0,
                pid: c.pid,
                minimized: c.workspace.name === hiddenPlace,
                order: c.focusHistoryID,
                handle: handles[c.address.slice(2)] ?? null
            })).sort((a, b) => a.order - b.order);
            if (done)
                done();
        });
    }

    /**
     * The windows that are in sight on a screen, the uppermost first, with their place on it.
     * Of what refresh() found.
     */
    function inSight(screen): var {
        const monitor = Hyprland.monitorFor(screen);
        if (!monitor)
            return [];
        const special = monitor.lastIpcObject?.specialWorkspace?.name ?? "";
        const above = w => (special && w.workspace === special ? 4 : 0) + (w.fullscreen ? 2 : 0) + (w.floating ? 1 : 0);
        return clients.filter(w => w.monitor === monitor.id && (w.pinned || special && w.workspace === special || w.workspaceId === monitor.activeWorkspace?.id))
            .map(w => ({ x: w.x - monitor.x, y: w.y - monitor.y, w: w.w, h: w.h, above: above(w), window: w }))
            .sort((a, b) => b.above - a.above);
    }

    /** The installed app that a window belongs to, or null. */
    function app(appId: string): var {
        return appId ? DesktopEntries.heuristicLookup(appId) : null;
    }

    function icon(appId: string): string {
        return app(appId)?.icon ?? appId;
    }

    /** Runs something from hl.dsp.window on one window: act(address, "close"). */
    function act(address: string, what: string, options): void {
        Hypr.dispatch(`hl.dsp.window.${what}(${Hypr.lua(Object.assign({ window: `address:${address}` }, options ?? {}))})`);
    }

    function focus(address: string): void {
        const client = clients.find(c => c.address === address);
        if (client?.minimized)
            act(address, "move", { workspace: here() });
        Hypr.dispatch(`hl.dsp.focus({ window = "address:${address}" })`);
    }

    /** The workspace in use, the way Hyprland wants it in a command. */
    function here(): string {
        const ws = Hyprland.focusedWorkspace;
        return !ws ? "1" : ws.id > 0 ? `${ws.id}` : `name:${ws.name}`;
    }

    function active(): string {
        const address = Hyprland.activeToplevel?.address;
        return address ? `0x${address}` : "";
    }

    function minimize(address: string): void {
        const which = address || active();
        if (which)
            act(which, "move", { workspace: hiddenPlace, follow: false });
    }

    /** Brings back the window that was put away last. */
    function restoreLast(): void {
        refresh(() => {
            const last = clients.find(c => c.minimized);
            if (last)
                focus(last.address);
        });
    }

    // ----- the apps that were closed last -----

    property var closed: []         // their app ids, the newest first
    property var known: ({})        // address -> app id, as a closed window has only its address left

    Component.onCompleted: Hypr.json("clients", list => {
        for (const c of list)
            known[c.address.slice(2)] = c.class;
    })

    Connections {
        target: Hyprland
        function onRawEvent(event): void {
            if (event.name === "openwindow") {
                const [address, , app] = event.parse(4);
                root.known[address] = app;
            } else if (event.name === "closewindow") {
                const app = root.known[event.data];
                delete root.known[event.data];
                if (app)
                    root.closed = [app, ...root.closed].slice(0, 12);
            } else if (event.name === "submap") {
                root.submap = event.data;
            }
        }
    }

    /** Opens the app again that was closed last, and with the next call the one before. */
    function reopen(): void {
        const i = closed.findIndex(id => Apps.find(id));
        if (i < 0)
            return Indicator.say("history", "No app was closed yet");
        const app = Apps.find(closed[i]);
        closed = closed.slice(i + 1);
        Apps.launch(app, null);
        Indicator.say("history", app.name);
    }

    // The set of keys that Hyprland uses right now, "" = the usual ones
    property string submap: ""

    /** Stops the program of a window and everything it started, or lets it go on. */
    function pause(client): void {
        pauser.name = app(client.app)?.name ?? client.app;
        pauser.exec([`${Paths.scripts}/pause-app.sh`, `${client.pid}`, `${Quickshell.processId}`]);
    }

    Process {
        id: pauser
        property string name
        stdout: StdioCollector {
            onStreamFinished: {
                const now = text.trim();
                if (now)
                    Indicator.say(now === "paused" ? "pause_circle" : now === "running" ? "play_circle" : "block", now === "paused" ? `${pauser.name} is paused. The same again lets it go on`
                        : now === "running" ? `${pauser.name} goes on` : "Aether itself would stop, too");
            }
        }
    }

    // ----- each screen with its own workspaces, if you switched that on -----

    /** The laptop's own screen first, then the others from left to right. The same as in hypr/aether-tools.lua. */
    readonly property var monitors: [...Hyprland.monitors.values].sort((a, b) => Screens.isLaptop(b) - Screens.isLaptop(a) || a.x - b.x || a.y - b.y)

    /** What comes before its first workspace: 0, 10, 20... */
    function before(monitor): int {
        return Config.windows.ownWorkspaces && monitor ? Math.max(0, monitors.indexOf(monitor)) * 10 : 0;
    }

    /** The number that you see and press for a workspace. */
    function numberOf(id: int): int {
        return Config.windows.ownWorkspaces && id > 0 ? (id - 1) % 10 + 1 : id;
    }

    /** How a workspace arranges its windows: "dwindle", "master", "lua:grid"... For good. */
    function setLayout(workspace: string, layout: string): void {
        const place = /^\d+$/.test(workspace) || workspace.startsWith("special:") ? workspace : `name:${workspace}`;
        HyprConf.changeNow("workspaces", Object.assign({}, HyprConf.workspaces, { [place]: Object.assign({}, HyprConf.workspaces[place], { layout }) }));
        layoutChanged();
    }

    signal layoutChanged()

    // "lua:" ones are in hypr/aether-layouts.lua
    readonly property var layoutNames: ({ dwindle: "Halves", master: "One big, others beside it", scrolling: "A row that scrolls", monocle: "One at a time", "lua:grid": "Grid", "lua:center": "One in the middle" })
    readonly property list<string> layouts: Object.keys(layoutNames)

    function nextLayout(): void {
        Hypr.json("activeworkspace", ws => {
            const next = layouts[(layouts.indexOf(ws.tiledLayout) + 1) % layouts.length];
            setLayout(ws.name, next);
            Indicator.say("auto_awesome_mosaic", layoutNames[next]);
        });
    }

    /**
     * Shows or hides a workspace that lies on top of the others. If nothing is on it, it
     * starts the command there. 'part' is how much of the screen's height it covers.
     */
    function scratchpad(name: string, command: string, part: real): void {
        Hypr.run(`require("aether-tools").scratchpad(${Hypr.lua(name)}, ${Hypr.lua(command)}, ${part})`, null);
    }

    function openScratchpad(name: string): void {
        const pad = Config.windows.scratchpads.find(p => p.name === name);
        scratchpad(pad ? pad.name.toLowerCase().replace(/[^a-z0-9]+/g, "-") : "scratchpad", pad?.command ?? "", 1);
    }

    function close(address: string): void {
        act(address, "close");
    }

    function kill(address: string): void {
        act(address, "kill");
    }
}

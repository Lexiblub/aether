pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs.config

/**
 * The open windows, and what can be done with them. The list is not kept up to date all
 * the time: whoever shows it asks for it with refresh().
 */
Singleton {
    id: root

    // Most recently used first. Plain data from Hyprland, plus 'handle' for a live picture.
    property list<var> clients: []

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

import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.services

/** Everything that can be done with one window, for the launcher's "This window" mode. */
Scope {
    id: root

    property var target: null       // as in Windows.clients

    function find(): void {
        target = Windows.clients.find(c => c.address === Windows.last) ?? Windows.clients[0] ?? null;
    }

    function act(name, symbol, what, options, desc): var {
        return { name, symbol, desc: desc ?? "", later: true, run: () => Windows.act(target.address, what, options) };
    }

    function tool(name, symbol, code, desc): var {
        return { name, symbol, desc: desc ?? "", later: true, run: () => Hypr.run(`require("aether-tools").${code}`) };
    }

    /** One that is remembered for all windows of the app. */
    function always(name, symbol, effects, desc): var {
        const rule = HyprConf.ruleFor(target.app) ?? {};
        const on = Object.keys(effects).every(k => JSON.stringify(rule[k]) === JSON.stringify(effects[k]));
        const off = {};
        for (const key of Object.keys(effects))
            off[key] = null;
        return { name: `${on ? "Not any more: " : ""}${name}`, symbol: on ? "check_circle" : symbol, desc: desc ?? `For all windows of ${appName()}, from now on`, later: true,
            run: () => HyprConf.setRule(target.app, on ? off : effects) };
    }

    function appName(): string {
        return Windows.app(target.app)?.name ?? target.app;
    }

    function layout(name, symbol, id, desc): var {
        const current = Hyprland.workspaces.values.find(w => w.id === target.workspaceId)?.lastIpcObject?.tiledLayout;
        return { name: `Arrange the workspace: ${name}`, symbol: current === id ? "check_circle" : symbol, desc, later: true, run: () => Windows.setLayout(target.workspace, id) };
    }

    readonly property var all: {
        if (!target)
            return [];
        const w = target;
        const places = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10].filter(n => n !== w.workspaceId);
        const screens = Hyprland.monitors.values.filter(m => m.id !== w.monitor);
        return [
            act(w.floating ? "Put it back between the others" : "Let it float", w.floating ? "grid_view" : "picture_in_picture_small", "float", { action: "toggle" }, w.floating ? "Tiled again" : "Free to move, on top of the others"),
            act(w.fullscreen ? "End full screen" : "Full screen", "fullscreen", "fullscreen", { mode: "fullscreen" }),
            act("As large as possible", "open_in_full", "fullscreen", { mode: "maximized" }, "The bar stays"),
            tool(w.pinned ? "Back to normal size" : "Small in the corner", "picture_in_picture_alt", `corner_window(${Hypr.lua(w.address)})`, w.pinned ? "" : "On top, on every workspace"),
            { name: "Put it away", symbol: "minimize", desc: "Super + Shift + H brings it back", later: true, run: () => Windows.minimize(w.address) },
            ...(w.floating ? [act("Center it", "center_focus_strong", "center", {}), act(w.pinned ? "Only on this workspace" : "Show it on every workspace", "keep", "pin", {})] : []),
            { name: "Group with the next one", symbol: "tab", desc: "Like tabs. The same again takes the group apart", later: true, run: () => Hypr.dispatch("hl.dsp.group.toggle()") },
            ...(w.pid !== Quickshell.processId ? [{ name: "Pause the program, or let it go on", symbol: "pause_circle", desc: "While it is paused it uses no processor time", later: true, run: () => Windows.pause(w) }] : []),
            { name: "Close it", symbol: "close", later: true, run: () => Windows.close(w.address) },
            { name: "Force it to quit", symbol: "dangerous", desc: "What is not saved gets lost", later: true, run: () => Windows.kill(w.address) },

            ...screens.map(m => act(`Move it to the other screen${screens.length > 1 ? `: ${m.name}` : ""}`, "tv_displays", "move", { monitor: m.name })),
            ...places.map(n => act(`Move it to workspace ${n}`, "move_item", "move", { workspace: `${n}`, follow: false })),

            ...[100, 90, 80, 70].map(p => act(`Opacity ${p}%`, "opacity", "set_prop", { prop: "opacity", value: `${p / 100} override` }, "Until you close it")),

            always("always float", "picture_in_picture_small", { float: true, center: true }),
            always(`always open on workspace ${w.workspaceId > 0 ? w.workspaceId : 1}`, "move_item", { workspace: `${w.workspaceId > 0 ? w.workspaceId : 1} silent` }),
            always("always see-through", "opacity", { opacity: "0.88 0.8" }),
            always("never see-through", "contrast", { opaque: true }),
            always("hide it when you share your screen", "visibility_off", { no_screen_share: true }),
            always("keep the screen on while it is in use", "coffee", { idle_inhibit: "focus" }),
            always("remember its size", "aspect_ratio", { persistent_size: true }),
            ...(HyprConf.ruleFor(w.app) ? [{ name: `Forget everything about ${appName()}`, symbol: "restart_alt", desc: "Its rules from this menu", later: true,
                run: () => HyprConf.changeNow("rules", HyprConf.rules.filter(r => r.app !== w.app)) }] : []),

            layout("halves", "splitscreen", "dwindle", "Every new window takes half of the last one"),
            layout("one large", "view_sidebar", "master", "The others are next to it"),
            layout("side by side, without end", "view_column", "scrolling", "Scroll through them"),
            layout("one at a time", "crop_square", "monocle", "Each one fills the screen"),
            layout("grid", "grid_view", "lua:grid", "All the same size"),
            layout("one in the middle", "view_week", "lua:center", "The others left and right of it"),

            { name: "Copy its app ID", symbol: "content_copy", desc: w.app, run: () => Apps.copy(w.app) }
        ];
    }
}

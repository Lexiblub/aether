pragma Singleton
import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.config

/**
 * Apps that open together, each in its place, such as everything for work. You open them
 * once and save that under a name. Config.windows.arrangements keeps them.
 */
Singleton {
    id: root

    readonly property var list: [...Config.windows.arrangements]

    /** For keys and the launcher. */
    readonly property var actions: list.map(a => ({
        id: `arrangement:${a.name}`, group: "Your arrangements", name: `Open together: ${a.name}`, desc: `${a.windows.length} apps, each in its place`, symbol: "space_dashboard",
        words: "arrangement project workspace session layout", run: () => open(a.name)
    }))

    /** Remembers what is open right now. */
    function save(name: string): void {
        if (!name.trim())
            return;
        Restore.describe(windows => {
            const now = { name: name.trim(), windows };
            Config.windows.arrangements = list.some(a => a.name === now.name) ? list.map(a => a.name === now.name ? now : a) : [...list, now];
            Indicator.say("space_dashboard", `${now.name}: ${windows.length} ${windows.length === 1 ? "app" : "apps"}`);
        });
    }

    function remove(name: string): void {
        Config.windows.arrangements = list.filter(a => a.name !== name);
    }

    function open(name: string): void {
        const wanted = list.find(a => a.name === name);
        if (!wanted)
            return;
        Windows.refresh(() => {
            const there = [...Windows.clients];
            for (const w of wanted.windows) {
                const i = there.findIndex(c => c.app === w.app);
                if (i < 0)
                    Restore.open(w);
                else
                    put(there.splice(i, 1)[0], w);
            }
            Indicator.say("space_dashboard", name);
        });
    }

    /** It is open already: only its place is missing. */
    function put(client, w): void {
        const place = `${w.workspace}`;
        Windows.act(client.address, "move", { workspace: /^(special:|\d+$)/.test(place) ? place : `name:${place}`, follow: false });
        if (client.floating !== w.floating)
            Windows.act(client.address, "float", { action: w.floating ? "enable" : "disable" });
        if (w.floating) {
            Windows.act(client.address, "resize", { x: w.size[0], y: w.size[1] });
            Windows.act(client.address, "move", { x: w.at[0], y: w.at[1] });
        }
    }
}

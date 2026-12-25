pragma Singleton
import Quickshell
import Quickshell.Hyprland
import QtQuick

/** The layout of the keyboard, for people who type in more than one language. */
Singleton {
    id: root

    property list<string> list: []      // "us", "de"
    property list<string> variants: []  // "", "nodeadkeys"
    property int index: 0
    property string name: ""            // "German"
    readonly property string code: (list[index] ?? "").toUpperCase()

    Component.onCompleted: refresh()

    function refresh(): void {
        Hypr.json("devices", d => {
            const main = d.keyboards.find(k => k.main) ?? d.keyboards[0];
            if (!main)
                return;
            variants = (main.variant ?? "").split(",").map(v => v.trim());
            list = main.layout.split(",").map(l => l.trim()).filter(l => l);
            index = main.active_layout_index ?? 0;
            name = main.active_keymap;
        });
    }

    function next(): void {
        Hypr.request("switchxkblayout current next", null);
    }

    Connections {
        target: Hyprland

        function onRawEvent(event): void {
            if (event.name === "activelayout") {
                const before = root.name;
                root.refresh();
                if (root.list.length > 1 && before && !event.data.endsWith(`,${before}`))
                    Indicator.say("keyboard", event.data.slice(event.data.lastIndexOf(",") + 1));
            } else if (event.name === "configreloaded") {
                root.refresh();
            }
        }
    }
}

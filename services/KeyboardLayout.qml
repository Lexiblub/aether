pragma Singleton
import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.config

/** The layout of the keyboard, for people who type in more than one language. */
Singleton {
    id: root

    property list<string> list: []      // "us", "de"
    property list<string> variants: []  // "", "nodeadkeys"
    property int index: 0
    property string name: ""            // "German"
    readonly property string code: (list[index] ?? "").toUpperCase()
    property bool capsLock: false

    Component.onCompleted: refresh()

    function refresh(): void {
        Hypr.json("devices", d => {
            const main = d.keyboards.find(k => k.main) ?? d.keyboards[0];
            if (!main)
                return;
            variants = (main.variant ?? "").split(",").map(v => v.trim());
            list = main.layout.split(",").map(l => l.trim()).filter(l => l);
            index = main.active_layout_index ?? 0;
            const window = memory.window || Hyprland.activeToplevel?.address;
            if (window)
                memory.layouts[window] = index;
            name = main.active_keymap;
            const caps = d.keyboards.some(k => k.capsLock);
            if (caps !== capsLock) {
                capsLock = caps;
                if (say.asked && Config.osd.capsLock && !Visibilities.locked)
                    Indicator.say("keyboard_capslock", caps ? "Caps Lock is on" : "Caps Lock is off");
            }
            say.asked = false;
        });
    }

    function next(): void {
        Hypr.request("switchxkblayout current next", null);
    }

    // ----- each window with its own -----

    readonly property var memory: ({ window: "", layouts: {} })     // the address of a window: its layout

    function windowChanged(address: string): void {
        memory.window = address;
        if (!address || list.length < 2)
            return;
        const wanted = memory.layouts[address] ?? 0;
        if (wanted === index)
            return;
        quiet.restart();
        Hypr.request(`switchxkblayout current ${wanted}`, null);
    }

    Timer {
        id: quiet       // it changes because of the window, so there is nothing to say
        interval: 300
    }

    /** The key was pressed. Hyprland knows a moment later what that did. */
    function capsPressed(): void {
        say.asked = true;
        say.restart();
    }

    Timer {
        id: say
        property bool asked: false
        interval: 60
        onTriggered: root.refresh()
    }

    Connections {
        target: Hyprland

        function onRawEvent(event): void {
            if (event.name === "activelayout") {
                const before = root.name;
                root.refresh();
                if (root.list.length > 1 && before && !event.data.endsWith(`,${before}`) && !quiet.running)
                    Indicator.say("keyboard", event.data.slice(event.data.lastIndexOf(",") + 1));
            } else if (event.name === "configreloaded") {
                root.refresh();
            } else if (event.name === "activewindowv2" && Config.input.layoutPerWindow) {
                root.windowChanged(event.data);
            } else if (event.name === "closewindow") {
                delete root.memory.layouts[event.data];
            }
        }
    }
}

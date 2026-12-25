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
                if (root.list.length > 1 && before && !event.data.endsWith(`,${before}`))
                    Indicator.say("keyboard", event.data.slice(event.data.lastIndexOf(",") + 1));
            } else if (event.name === "configreloaded") {
                root.refresh();
            }
        }
    }
}

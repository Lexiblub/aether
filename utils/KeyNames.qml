pragma Singleton
import Quickshell
import QtQuick

/** Hyprland's names for keys, the way a person would say them. */
Singleton {
    id: root

    readonly property var mods: [["Super", 64], ["Ctrl", 4], ["Alt", 8], ["Shift", 1]]
    readonly property var names: ({
        period: ".", comma: ",", slash: "/", minus: "-", equal: "=", plus: "+", semicolon: ";", apostrophe: "'", grave: "`", backslash: "\\", bracketleft: "[", bracketright: "]",
        left: "←", right: "→", up: "↑", down: "↓", return: "Enter", escape: "Esc", print: "Print", prior: "Page up", next: "Page down", page_up: "Page up", page_down: "Page down",
        "mouse:272": "left button", "mouse:273": "right button", "mouse:274": "middle button", mouse_down: "wheel down", mouse_up: "wheel up", "code:49": "key left of 1",
        xf86audioraisevolume: "Volume up", xf86audiolowervolume: "Volume down", xf86audiomute: "Mute", xf86audiomicmute: "Mic mute", xf86audioplay: "Play", xf86audiopause: "Pause",
        xf86audionext: "Next", xf86audioprev: "Previous", xf86audiostop: "Stop", xf86monbrightnessup: "Brightness up", xf86monbrightnessdown: "Brightness down", xf86kbdbrightnessup: "Keyboard light up",
        xf86kbdbrightnessdown: "Keyboard light down", xf86kbdlightonoff: "Keyboard light", xf86rotationlocktoggle: "Rotation lock", xf86display: "Display", xf86calculator: "Calculator",
        xf86explorer: "Files", xf86mail: "Mail", xf86search: "Search", xf86homepage: "Browser", xf86tools: "Tools", xf86touchpadtoggle: "Touchpad", xf86poweroff: "Power", xf86launcha: "Launch A"
    })

    /** For one bind from 'hyprctl binds'. */
    function pretty(bind): string {
        const key = bind.key || (bind.keycode ? `code:${bind.keycode}` : "any key");
        return [...mods.filter(m => bind.modmask & m[1]).map(m => m[0]), keyName(key)].join(" + ");
    }

    function keyName(key: string): string {
        const known = names[key.toLowerCase()];
        return known ?? (key.length === 1 ? key.toUpperCase() : key.replace(/^XF86/, "").replace(/_/g, " "));
    }

    /** "SUPER + SHIFT + S" as "Super + Shift + S" */
    function prettyKeys(keys: string): string {
        const parts = keys.split("+").map(p => p.trim()).filter(p => p);
        const key = parts.pop() ?? "";
        const said = parts.map(p => p.toUpperCase());
        return [...mods.filter(m => said.includes(m[0].toUpperCase())).map(m => m[0]), keyName(key)].join(" + ");
    }

    /** What 'hyprctl binds' says as a list for people: { keys, what, mine }. Aether's come first. */
    function list(binds): var {
        const mine = [], yours = [];
        for (const b of binds) {
            if (b.submap || b.release)
                continue;
            const aether = b.description.startsWith("Aether: ");
            const entry = { keys: pretty(b), what: aether ? b.description.slice(8) : b.description || what(b.dispatcher), mine: aether };
            // "Super + 1" to "Super + 0" as one
            const same = yours.find(y => !aether && y.what === entry.what && y.keys.replace(/[^+ ]+$/, "") === entry.keys.replace(/[^+ ]+$/, ""));
            if (same)
                same.keys = `${same.keys.replace(/ …  .*$/, "")} …  ${entry.keys.split(" + ").pop()}`;
            else
                (aether ? mine : yours).push(entry);
        }
        return [...mine, ...yours];
    }

    /** What a bind without a description does, as well as Hyprland says it. */
    function what(dispatcher: string): string {
        const name = dispatcher.replace(/^HL\.Dispatcher\((.*)\)$/, "$1");
        return ({ exec_cmd: "Runs a command", exec_raw: "Runs a command", focus: "Go there", move: "Move the window", close: "Close the window", kill: "Force the window to quit",
            fullscreen: "Full screen", float: "Let the window float", pseudo: "Keep the window's own size", layout: "Change the tiling", exit: "Log out", drag: "Move windows with the pointer",
            resize: "Resize windows", toggle_special: "Show the scratchpad", global: "Something in the shell", pin: "Keep on every workspace", __lua: "Runs your own function" })[name] ?? name.replace(/_/g, " ");
    }
}

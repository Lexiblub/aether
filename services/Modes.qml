pragma Singleton
import Quickshell
import Quickshell.Hyprland
import QtQuick

/** Game mode and focus mode: a few settings that change together, for a while. */
Singleton {
    id: root

    property bool game: false       // everything for speed: no animations, blur or gaps
    property bool focus: false      // fewer distractions: other windows dimmed, no popups, no bar

    readonly property var gameOptions: ({
        "animations.enabled": false, "decoration.blur.enabled": false, "decoration.shadow.enabled": false,
        "decoration.rounding": 0, "general.gaps_in": 0, "general.gaps_out": 0, "general.border_size": 1
    })
    readonly property var focusOptions: ({ "decoration.dim_inactive": true, "decoration.dim_strength": 0.45 })

    property bool wasQuiet: false   // do not disturb was already on before

    onGameChanged: changed("game", game, focus, gameOptions)
    onFocusChanged: changed("focus", focus, game, focusOptions)

    function changed(name: string, on: bool, other: bool, options): void {
        hold(name, on, options);
        if (other)
            return;
        if (on)
            wasQuiet = Notifs.dnd;
        Notifs.dnd = on || wasQuiet;
    }

    function hold(name: string, on: bool, options): void {
        Hypr.run(`require("aether-tools").${on ? "override" : "release"}(${Hypr.lua(name)}${on ? `, ${Hypr.lua(options)}` : ""})`);
    }

    Connections {
        target: Hyprland
        enabled: root.game || root.focus

        function onRawEvent(event): void {
            if (event.name !== "configreloaded")
                return;
            // Hyprland is back to what the config says
            if (root.game)
                root.hold("game", true, root.gameOptions);
            if (root.focus)
                root.hold("focus", true, root.focusOptions);
        }
    }
}

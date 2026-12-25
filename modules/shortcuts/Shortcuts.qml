import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.services

/**
 * Every action is a global shortcut of Hyprland. hypr/aether-binds.lua gives keys to
 * some. For your own config: hl.bind("SUPER + Space", hl.dsp.global("aether:launcher"))
 */
Variants {
    model: Actions.all.map(a => a.id)

    GlobalShortcut {
        required property string modelData

        appid: "aether"
        name: modelData
        onPressed: Actions.run(modelData, "")
    }
}

import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.services

/**
 * Every action is a global shortcut of Hyprland, also those of extensions, your own modes and arrangements.
 * hypr/aether-binds.lua gives keys to some. For your own config:
 * hl.bind("SUPER + Space", hl.dsp.global("aether:launcher"))
 */
Variants {
    model: [...Actions.all, ...Actions.own()].map(a => a.id)

    GlobalShortcut {
        required property string modelData

        appid: "aether"
        name: modelData
        onPressed: Actions.run(modelData, "")
        onReleased: Actions.find(modelData)?.up?.()
    }
}

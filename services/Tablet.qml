pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/**
 * Is the laptop folded into a tablet, or its keyboard taken off? Hyprland hears that from
 * the switch in the hinge and leaves a note, see hypr/aether-laptop.lua.
 */
Singleton {
    id: root

    property bool folded: false
    property var manual: undefined      // you switched it by hand. Counts until it is folded again
    onFoldedChanged: manual = undefined
    readonly property bool on: manual ?? folded
    readonly property bool touch: Config.touch.edges === "always" || Config.touch.edges === "tablet" && on

    onOnChanged: {
        if (!on)
            ScreenKeyboard.open = false;
    }

    function toggle(): void {
        manual = !on;
    }

    FileView {
        path: `${Paths.runtime}/aether-tablet`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.folded = text().trim() === "1"
    }
}

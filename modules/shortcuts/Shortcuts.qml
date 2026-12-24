import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.services

/**
 * Hyprland global shortcuts. hypr/aether-binds.lua gives them keys. To use one
 * in your own config: hl.bind("SUPER + Space", hl.dsp.global("aether:launcher"))
 */
Scope {
    GlobalShortcut {
        appid: "aether"
        name: "launcher"
        onPressed: Visibilities.toggle("launcher", "")
    }
    GlobalShortcut {
        appid: "aether"
        name: "clipboard"
        onPressed: Visibilities.toggle("launcher", ";")
    }
    GlobalShortcut {
        appid: "aether"
        name: "emoji"
        onPressed: Visibilities.toggle("launcher", ":")
    }
    GlobalShortcut {
        appid: "aether"
        name: "controlcenter"
        onPressed: Visibilities.toggle("controlcenter", "")
    }
    GlobalShortcut {
        appid: "aether"
        name: "session"
        onPressed: Visibilities.toggle("session", "")
    }
    GlobalShortcut {
        appid: "aether"
        name: "assistant"
        onPressed: Visibilities.toggle("assistant", "")
    }
    GlobalShortcut {
        appid: "aether"
        name: "settings"
        onPressed: Visibilities.toggle("settings", "")
    }
    GlobalShortcut {
        appid: "aether"
        name: "lock"
        onPressed: Visibilities.locked = true
    }
    GlobalShortcut {
        appid: "aether"
        name: "dnd"
        onPressed: Notifs.toggleDnd()
    }
    GlobalShortcut {
        appid: "aether"
        name: "mediaToggle"
        onPressed: Players.playPause()
    }
    GlobalShortcut {
        appid: "aether"
        name: "mediaNext"
        onPressed: Players.next()
    }
    GlobalShortcut {
        appid: "aether"
        name: "mediaPrev"
        onPressed: Players.previous()
    }
    GlobalShortcut {
        appid: "aether"
        name: "volumeUp"
        onPressed: Audio.increment()
    }
    GlobalShortcut {
        appid: "aether"
        name: "volumeDown"
        onPressed: Audio.decrement()
    }
    GlobalShortcut {
        appid: "aether"
        name: "volumeMute"
        onPressed: Audio.toggleMute()
    }
    GlobalShortcut {
        appid: "aether"
        name: "micMute"
        onPressed: Audio.toggleMicMute()
    }
    GlobalShortcut {
        appid: "aether"
        name: "brightnessUp"
        onPressed: Brightness.increment()
    }
    GlobalShortcut {
        appid: "aether"
        name: "brightnessDown"
        onPressed: Brightness.decrement()
    }
    GlobalShortcut {
        appid: "aether"
        name: "kbdLightUp"
        onPressed: KeyboardLight.increment()
    }
    GlobalShortcut {
        appid: "aether"
        name: "kbdLightDown"
        onPressed: KeyboardLight.decrement()
    }
    GlobalShortcut {
        appid: "aether"
        name: "kbdLightToggle"
        onPressed: KeyboardLight.toggle()
    }
    GlobalShortcut {
        appid: "aether"
        name: "autoRotate"
        onPressed: ScreenRotation.toggleAuto()
    }
}

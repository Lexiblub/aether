import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.services

/**
 * Hyprland global shortcuts. Bound in hypr/binds.conf as:
 *   bind = SUPER, Space, global, aether:launcher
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
        name: "brightnessUp"
        onPressed: Brightness.increment()
    }
    GlobalShortcut {
        appid: "aether"
        name: "brightnessDown"
        onPressed: Brightness.decrement()
    }
}

import Quickshell.Hyprland
import QtQuick
import qs.config
import qs.services

/** On the desktop. Rests while there are windows in front of it. */
Item {
    id: root
    property var entry: ({})

    implicitWidth: 420
    implicitHeight: 110

    Waves {
        anchors.fill: parent
        visible: true
        opacity: main?.on ? 1 : 0
        watching: Players.isPlaying && !(Hyprland.focusedWorkspace?.toplevels.values.length)
        color: Theme.alpha(Theme.primary, 0.85)
    }
}

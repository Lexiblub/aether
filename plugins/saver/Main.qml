import Quickshell
import QtQuick
import qs.services

Scope {
    id: root

    property bool shown: false
    readonly property bool allowed: !Battery.present || Battery.pluggedIn || Plugins.option("saver", "onBattery", false)

    // Programs that play a video ask for the screen to stay on. That counts here, too
    IdleTimer {
        active: root.allowed && !Visibilities.locked
        after: Plugins.option("saver", "after", 3) * 60
        onIsIdleChanged: {
            if (isIdle && !Visibilities.locked)
                root.shown = true;
        }
    }

    readonly property bool locked: Visibilities.locked
    onLockedChanged: shown = false

    readonly property list<var> actions: [
        { id: "saver", name: "Screensaver", desc: "Until you touch something", symbol: "bedtime", words: "screen saver dark", run: () => shown = true }
    ]

    LazyLoader {
        active: root.shown
        Saver {
            onDone: root.shown = false
        }
    }
}

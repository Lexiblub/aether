pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config

/** Tells you to look away from the screen now and then, if you want that. */
Singleton {
    id: root

    readonly property bool wanted: Config.time.breakEvery > 0
    // Time away from the laptop is a break, and nobody wants to be told in a call or a film
    readonly property bool resting: away.isIdle || Visibilities.locked

    onRestingChanged: {
        if (!resting && wanted)
            work.restart();
    }

    IdleTimer {
        id: away
        active: root.wanted
        after: 180
    }

    Timer {
        id: work
        interval: Math.max(1, Config.time.breakEvery) * 60000
        running: root.wanted && !root.resting
        repeat: true
        onTriggered: {
            if (!Notifs.quiet && !Windows.fullscreen && !Privacy.mic)
                message.running = true;
        }
    }

    Process {
        id: message
        command: ["notify-send", "--app-name=Breaks", "--icon=appointment-soon-symbolic", "--expire-time=20000", "Look away for a moment", `You have been at it for ${Config.time.breakEvery === 1 ? "a minute" : `${Config.time.breakEvery} minutes`}. Look at something far away, or stretch a little.`]
    }
}

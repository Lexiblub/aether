import Quickshell
import QtQuick

/**
 * Says when it is time to ask a server again. Not without a network, not in one with limited
 * data, and not while the screen is locked. After that, soon.
 */
Scope {
    id: root

    property bool active: true
    property int minutes: 60            // 0 = never
    property real last: 0               // when that was the last time. Keep it if a restart should not ask again
    readonly property bool ready: active && minutes > 0 && Network.connected && !Visibilities.locked

    signal due()

    /** Whether it is time or not. */
    function now(): void {
        last = Date.now();
        due();
    }

    onReadyChanged: if (ready)
        soon.restart()

    Timer {
        id: soon
        running: root.ready
        interval: 8000
        onTriggered: root.look()
    }
    Timer {
        // Timers stand still while the laptop sleeps. So this one looks more often than it has to
        running: root.ready
        interval: Math.min(root.minutes, 10) * 60000
        repeat: true
        onTriggered: root.look()
    }

    function look(): void {
        if (Date.now() - last > minutes * 60000 - 5000)
            Network.unlessLimited(() => root.now());
    }
}

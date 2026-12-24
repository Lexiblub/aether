import Quickshell.Wayland
import QtQuick

/**
 * Tells when nobody has touched the laptop for a while.
 *
 * Quickshell 0.3's IdleMonitor never fires again once its timeout has changed
 * while it was running. So this one is off during a change: 'enabled' is false
 * until 'timeout' has caught up with 'after'.
 */
IdleMonitor {
    id: root

    property bool active: true
    property int after: 0           // seconds, 0 = never

    timeout: 0
    enabled: active && after > 0 && timeout === after
    onAfterChanged: Qt.callLater(() => root.timeout = root.after)
}

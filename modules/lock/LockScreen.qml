import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.services

/**
 * Session lock on the ext-session-lock-v1 protocol.
 * Fail-closed by design: while locked, the compositor will not reveal the
 * session even if this process crashes. Unlock happens ONLY via PAM here —
 * there is no IPC unlock path.
 */
WlSessionLock {
    id: lock

    locked: Visibilities.locked

    WlSessionLockSurface {
        LockSurface {
            anchors.fill: parent
            screenName: screen?.name ?? ""
            onUnlocked: Visibilities.locked = false
        }
    }
}

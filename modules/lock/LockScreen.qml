import Quickshell
import Quickshell.Services.Pam
import Quickshell.Wayland
import QtQuick
import qs.config
import qs.services

/**
 * Session lock on the ext-session-lock-v1 protocol.
 * Fail-closed by design: while locked, the compositor will not reveal the
 * session even if this process crashes. Unlock happens ONLY via PAM here —
 * there is no IPC unlock path.
 */
Scope {
    id: root

    // A shell that ended while the screen was locked leaves it locked. Hyprland only lets this one
    // take over with an option, and refuses it otherwise. hypr/aether-startup.lua sets that, but
    // what counts now may be something else, such as half of an update. The other two bring the
    // screen back, as nobody here knows that it is off.
    // Only looked at once, at the start: a lock that you ask for later must never wait.
    property bool mayLock: false
    Component.onCompleted: {
        if (Visibilities.locked && Hypr.available)
            Hypr.run("hl.config({ misc = { allow_session_lock_restore = true, key_press_enables_dpms = true, mouse_move_enables_dpms = true } })", () => mayLock = true);
        else
            mayLock = true;
    }
    Timer {
        // Without an answer it is better to try than to stay without a way to unlock
        running: !root.mayLock
        interval: 5000
        onTriggered: root.mayLock = true
    }

    WlSessionLock {
        id: lock

        locked: Visibilities.locked && root.mayLock

        WlSessionLockSurface {
            LockSurface {
                anchors.fill: parent
                screenName: screen?.name ?? ""
                fingerHint: finger.hint
                onUnlocked: Visibilities.locked = false
            }
        }
    }

    // ----- a finger, while you may also type your password -----

    PamContext {
        id: finger

        property string hint: ""        // "" = there is no reader, or you do not want it
        property int errors: 0
        property real since: 0
        readonly property bool wanted: lock.locked && Config.lock.fingerprint

        configDirectory: `${Quickshell.shellDir}/assets/pam`
        config: "fingerprint"

        onActiveChanged: {
            if (active)
                since = Date.now();
        }
        onWantedChanged: {
            hint = "";
            errors = 0;
            if (wanted)
                start();
            else if (active)
                abort();
        }
        onPamMessage: {
            if (!messageIsError)
                hint = "or touch the reader";
        }
        onCompleted: result => {
            if (!wanted)
                return;
            if (result === PamResult.Success) {
                Visibilities.locked = false;
                return;
            }
            // A wrong finger, or nobody came for half a minute. Without a reader it gives up
            errors = result === PamResult.Error && Date.now() - since < 5000 ? errors + 1 : 0;
            hint = errors > 3 ? "" : result === PamResult.Error ? hint : "This finger did not fit";
            if (errors <= 3)
                again.restart();
        }
        onError: {
            if (wanted && ++errors <= 3)
                again.restart();
        }
    }

    Timer {
        id: again
        interval: 1200
        onTriggered: {
            if (finger.wanted && !finger.active)
                finger.start();
        }
    }
}

pragma Singleton
import Quickshell
import Quickshell.Services.Polkit
import QtQuick

/**
 * Asks for your password when a program needs more rights, such as for changing the
 * system. Polkit checks it, Aether only passes it on. If another program does that
 * already, such as hyprpolkitagent, that one stays in charge.
 */
Singleton {
    id: root

    readonly property bool active: agent.isActive
    readonly property var flow: agent.flow
    property int attempts: 0        // wrong ones, for the current question

    PolkitAgent {
        id: agent
        onAuthenticationRequestStarted: root.attempts = 0
    }

    Connections {
        target: agent.flow
        ignoreUnknownSignals: true
        function onAuthenticationFailed(): void {
            root.attempts++;
        }
    }
}

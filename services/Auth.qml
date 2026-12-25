pragma Singleton
import Quickshell
import Quickshell.Io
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
    property bool answered: false   // choosing somebody else ends a question, too, but nothing was wrong
    property string reason: ""      // what for, in plain words, if Aether itself asked

    function answer(password: string): void {
        answered = true;
        flow.submit(password);
    }

    /** Polkit only knows the command. Call this right before something of Aether runs pkexec. */
    function explain(why: string): void {
        soon.why = why;
        soon.restart();
    }
    Timer {
        id: soon
        property string why: ""
        interval: 10000
        onTriggered: why = ""
    }

    PolkitAgent {
        id: agent
        onAuthenticationRequestStarted: {
            root.attempts = 0;
            root.answered = false;
            if (!uncount.running)
                uncount.since = Qt.formatDateTime(new Date(), "yyyy-MM-dd HH:mm:ss");
            root.reason = flow.actionId === "org.freedesktop.policykit.exec" ? soon.why : "";
            soon.why = "";
            // Several people may allow it: begin with the one who sits here
            for (const who of flow.identities) {
                if (!who.isGroup && who.string === Quickshell.env("USER") && flow.selectedIdentity !== who) {
                    flow.selectedIdentity = who;
                    uncount.again();
                }
            }
        }
    }

    Connections {
        target: agent.flow
        ignoreUnknownSignals: true
        function onAuthenticationFailed(): void {
            if (root.answered) {
                root.attempts++;
                uncount.running = false;
            }
            root.answered = false;
        }
        function onIsCompletedChanged(): void {
            if (target.isCompleted && !target.isSuccessful)
                uncount.again();
        }
    }

    // For Arch, a question that was closed is a wrong password, too, and three of them lock you out
    // for ten minutes, also on the lock screen. So this takes them back, unless there was a really
    // wrong one: here, or before this question
    Process {
        id: uncount
        property string since: ""
        function again(): void {
            running = false;
            running = root.attempts === 0 && !root.answered && !Visibilities.locked;
        }
        command: ["sh", "-c", `
            command -v faillock >/dev/null || exit 0
            for pause in 1 1 2 4 8; do      # it can take a moment until they are counted
                sleep $pause
                LC_ALL=C faillock --user "$USER" | awk -v since="$1" '/ V$/ { n++; if (substr($0, 1, 19) < since) before = 1 } END { exit !n || before }' &&
                    faillock --user "$USER" --reset
            done`, "sh", since]
    }
}

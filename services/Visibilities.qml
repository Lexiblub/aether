pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.utils

/** Which panels are open. Single source of truth for every drawer/overlay. */
Singleton {
    id: root

    property bool launcher: false
    property string launcherMode: ""    // "" apps | ":" emoji | ";" clipboard | ">" actions
    property bool controlcenter: false
    property bool session: false
    property bool assistant: false
    property bool capture: false
    property bool settings: false

    // Remembered outside of the shell. If the shell crashes or reloads while
    // locked, the compositor keeps the session locked, and the new shell has to
    // show the lock screen again or there would be no way to unlock it.
    property bool locked: lockFile.text() === "locked"
    onLockedChanged: lockFile.setText(locked ? "locked" : "")

    Binding {
        // Reloading the shell, when its files change, would lose the lock screen
        target: Quickshell
        property: "watchFiles"
        value: !root.locked
    }

    FileView {
        id: lockFile
        path: `${Paths.runtime}/aether-lock`
        blockLoading: true
        blockWrites: true
        printErrors: false
    }

    function open(name: string, arg: string): void {
        setPanel(name, true, arg);
    }

    function close(name: string): void {
        setPanel(name, false, "");
    }

    function toggle(name: string, arg: string): void {
        const cur = name === "launcher" ? launcher : root[name];
        setPanel(name, !cur, arg);
    }

    function closeAllPanels(): void {
        launcher = controlcenter = session = assistant = capture = false;
    }

    function setPanel(name: string, value: bool, arg: string): void {
        if (value && name !== "settings")
            closeAllPanels(); // exclusive: one overlay at a time

        switch (name) {
        case "launcher":
            launcherMode = value ? (arg || "") : "";
            launcher = value;
            break;
        case "controlcenter": controlcenter = value; break;
        case "session": session = value; break;
        case "assistant": assistant = value; break;
        case "capture": capture = value; break;
        case "settings": settings = value; break;
        }
    }
}

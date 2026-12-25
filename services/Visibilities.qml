pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.utils

/** Which panels and windows of the shell are open. Single source of truth for all of them. */
Singleton {
    id: root

    property string current: ""     // the open panel. Only one at a time, "" = none
    property string arg: ""         // what it was opened with, such as ":" for the launcher's emoji

    // These are normal windows. They stay open while you do something else.
    readonly property list<string> windowNames: ["settings", "tasks", "welcome"]
    property list<string> windows: []
    property string settingsPage: ""

    readonly property bool launcher: current === "launcher"
    readonly property bool controlcenter: current === "controlcenter"

    // Remembered outside of the shell. If the shell crashes or reloads while
    // locked, the compositor keeps the session locked, and the new shell has to
    // show the lock screen again or there would be no way to unlock it.
    property bool locked: lockFile.text() === "locked"
    onLockedChanged: {
        lockFile.setText(locked ? "locked" : "");
        if (locked)
            closeAllPanels();
    }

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

    function isOpen(name: string): bool {
        return current === name || windows.includes(name);
    }

    function open(name: string, what: string): void {
        if (locked)
            return;
        if (windowNames.includes(name)) {
            if (name === "settings" && what)
                settingsPage = what;
            if (!windows.includes(name))
                windows = [...windows, name];
            closeAllPanels();
        } else {
            arg = what || "";
            current = name;
        }
    }

    function close(name: string): void {
        if (current === name)
            closeAllPanels();
        else if (windows.includes(name))
            windows = windows.filter(w => w !== name);
    }

    function toggle(name: string, what: string): void {
        if (isOpen(name))
            close(name);
        else
            open(name, what);
    }

    function closeAllPanels(): void {
        current = "";
        arg = "";
    }
}

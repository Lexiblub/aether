pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/** Which panels and windows of the shell are open. Single source of truth for all of them. */
Singleton {
    id: root

    property string current: ""     // the open panel. Only one at a time, "" = none
    property string arg: ""         // what it was opened with, such as ":" for the launcher's emoji

    // Where on the bar it was opened, so that it can appear there. -1 = with a key
    property real along: -1

    // These are normal windows. They stay open while you do something else.
    readonly property list<string> windowNames: ["settings", "tasks", "welcome"]
    property list<string> windows: []
    property string settingsPage: ""
    property string taskSearch: ""      // what the task manager looks for when it opens

    property bool menuOpen: false       // a small menu, which gets the clicks until it closes
    // A click elsewhere closes the panel. Not while it waits for a menu, or for your password
    readonly property bool clicksClose: !menuOpen && !(Config.security.passwordDialog && Auth.active)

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
            if (name === "tasks")
                taskSearch = what || "";
            if (!windows.includes(name))
                windows = [...windows, name];
            closeAllPanels();
        } else {
            along = -1;
            arg = what || "";
            current = name;
        }
    }

    /** Like toggle(), and the panel appears next to that item in the bar. */
    function toggleFrom(item: Item, name: string, what: string): void {
        const place = item.mapToItem(null, item.width / 2, item.height / 2);
        toggle(name, what);
        along = ["left", "right"].includes(Config.bar.position) ? place.y : place.x;
    }

    function close(name: string): void {
        if (current === name)
            closeAllPanels();
        else if (windows.includes(name))
            windows = windows.filter(w => w !== name);
    }

    function toggle(name: string, what: string): void {
        // Asked for another part of it: go there
        const elsewhere = current === name && !!what && what !== arg;
        if (isOpen(name) && !elsewhere)
            close(name);
        else
            open(name, what);
    }

    function closeAllPanels(): void {
        current = "";
        arg = "";
    }
}

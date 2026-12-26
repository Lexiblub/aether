pragma Singleton
import Quickshell
import QtQuick

/** Letters on the screen, to get somewhere without the pointer. */
Singleton {
    id: root

    // "windows": a letter on each one. "pointer": the screen as a map of the keyboard
    property string mode: ""
    property int turn: 0        // the same key again: the next screen

    function toggle(what: string): void {
        if (mode === what && what === "pointer" && Quickshell.screens.length > 1 && turn < Quickshell.screens.length - 1) {
            turn++;
            return;
        }
        turn = 0;
        mode = mode === what ? "" : what;
        if (mode)
            Visibilities.closeAllPanels();
    }

    /** Clicks where the pointer is: button "left", "right" or "middle". */
    function click(button: string, times: int): void {
        mode = "";
        later.code = `require("aether-tools").click("${button}", ${times})`;
        later.restart();
    }

    Timer {
        // The letters have to be gone, so that the window there can have the keyboard
        id: later
        property string code
        interval: 90
        onTriggered: Hypr.run(code, null)
    }

    /** The place of a key among the 4 rows of 10 that have letters and digits, or -1. */
    function place(code: int): int {
        for (const [row, first] of [10, 24, 38, 52].entries())
            if (code >= first && code < first + 10)
                return row * 10 + code - first;
        return -1;
    }

    /** The letters for windows, the easiest to reach first. */
    readonly property string easy: "asdfghjklqwertyuiopzxcvbnm"

    /** The letter that was typed. With a layout that has others, the one that is there on a US keyboard. */
    function letter(event): string {
        const typed = event.text.toLowerCase();
        return /^[a-z]$/.test(typed) ? typed : "1234567890qwertyuiopasdfghjkl;zxcvbnm,./"[place(event.nativeScanCode)] ?? "";
    }
}

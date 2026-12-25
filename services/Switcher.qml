pragma Singleton
import Quickshell
import QtQuick

/**
 * Alt + Tab. Hyprland tells when Tab is pressed and when Alt is let go (see switch() in
 * hypr/aether-tools.lua). If you are quick, this switches without showing anything.
 */
Singleton {
    id: root

    property list<var> list: []     // most recently used first
    property int index: 0
    property bool open: false       // Alt is held
    property bool shown: false      // long enough to look at the list
    property bool released: false
    property int steps: 0

    function step(by: int): void {
        if (!open) {
            open = true;
            released = false;
            steps = 0;
            list = [];
            Windows.refresh(ready);
            patience.restart();
        }
        steps += by;
        choose();
    }

    function ready(): void {
        list = Windows.clients;
        if (!list.length)
            return cancel();
        choose();
        if (released)
            finish();
    }

    function choose(): void {
        if (!list.length)
            return;
        // On an empty workspace, the first press goes to the first window
        const start = list[0].order === 0 && list[0].address === Windows.active() ? 0 : -1;
        const n = list.length;
        index = (((start + steps) % n) + n) % n;
    }

    function finish(): void {
        if (!open)
            return;
        if (!list.length) {
            released = true;    // faster than the list
            return;
        }
        const chosen = list[index];
        cancel();
        Windows.focus(chosen.address);
    }

    function cancel(): void {
        open = false;
        shown = false;
        patience.stop();
    }

    Timer {
        id: patience
        interval: 130
        onTriggered: root.shown = root.open
    }
}

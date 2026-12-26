import QtQuick

/** Counts as someone who looks at the prices, as long as it is there. */
QtObject {
    property var main: null
    property var held: null

    function take(next: var): void {
        if (held)
            held.watchers--;
        held = next;
        if (held)
            held.watchers++;
    }
    onMainChanged: take(main)
    Component.onDestruction: take(null)
}

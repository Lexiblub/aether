import Quickshell.Io
import QtQuick

/**
 * Options in a JSON file, which you and the shell may both change.
 *
 * Quickshell puts the options back to what it just wrote or read, as soon as that is done.
 * If one changed in the meantime, it would be lost. So everything that changes together is
 * written together a moment later, in one go, and an old state is never read back.
 */
FileView {
    id: root

    property bool hold: false           // does not write, for example because of a typing mistake in the file
    property bool reading: false

    readonly property Timer soon: Timer {
        interval: 250
        onTriggered: root.save()
    }

    function save(): void {
        soon.stop();
        reading = false;                // writing stops it
        if (!hold)
            writeAdapter();
    }

    /** Reads what another program changed, unless there is something newer here. */
    function refresh(): void {
        if (soon.running)
            return;
        reading = true;
        reload();
    }

    blockWrites: true
    atomicWrites: true
    printErrors: false
    onFileChanged: refresh()
    onLoaded: reading = false
    onLoadFailed: reading = false
    onAdapterUpdated: reading ? save() : soon.restart()

    Component.onCompleted: waitForJob()     // before anyone sees the defaults, or changes one of them
    Component.onDestruction: {
        if (soon.running)
            save();
    }
}

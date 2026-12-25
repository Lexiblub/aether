import Quickshell
import QtQuick
import qs.services

/**
 * Loads a panel when it opens for the first time, and forgets it a while after it was
 * closed. So a feature that you do not use costs nothing, and one that you do use opens
 * at once the second time.
 */
Scope {
    id: root

    required property string name       // as in Visibilities.open(name)
    required property string file       // in modules/
    property int remember: 60           // seconds

    readonly property bool open: Visibilities.isOpen(name)
    onOpenChanged: open ? linger.stop() : linger.restart()

    LazyLoader {
        active: root.open || linger.running
        source: Qt.resolvedUrl(`../modules/${root.file}`)
    }

    Timer {
        id: linger
        interval: root.remember * 1000
    }
}

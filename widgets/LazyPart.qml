import Quickshell
import QtQuick

/**
 * A part of the shell that is only there while it is needed. A LazyLoader compiles its file
 * as soon as it knows the name, so this one tells it the name when it is needed for the
 * first time. That makes the start faster, and what you never use costs nothing.
 */
Scope {
    id: root

    required property string file       // in modules/
    property bool active: false
    property bool used: false

    onActiveChanged: used = used || active

    LazyLoader {
        active: root.used

        Scope {
            LazyLoader {
                active: root.active
                source: Qt.resolvedUrl(`../modules/${root.file}`)
            }
        }
    }
}

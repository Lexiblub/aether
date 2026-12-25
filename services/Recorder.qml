pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.utils

/** The screen recording that is running, if there is one. scripts/record.sh does the work. */
Singleton {
    id: root

    property bool active: false
    property real since: 0
    property int seconds: 0
    readonly property string time: `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, "0")}`

    function start(...options): void {
        Quickshell.execDetached([`${Paths.scripts}/record.sh`, "start", ...options]);
    }

    function stop(): void {
        Quickshell.execDetached([`${Paths.scripts}/record.sh`, "stop"]);
    }

    onActiveChanged: seconds = 0

    Timer {
        interval: 1000
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: root.seconds = Math.round((Date.now() - root.since) / 1000)
    }

    FileView {
        // The script writes when it started, and empties the file at the end
        path: `${Paths.runtime}/aether-recording`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            root.since = parseFloat(text()) * 1000 || 0;
            root.active = root.since > 0;
        }
    }
}

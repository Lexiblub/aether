import Quickshell.Io
import QtQuick
import qs.config
import qs.widgets

/** Whatever a command of yours prints, once a minute. */
StyledText {
    id: root
    property var entry: ({})

    text: output.text.replace(/\s+$/, "").split("\n").slice(0, 30).join("\n") || (entry.command ? "…" : "Choose a command")
    font.family: Appearance.font.mono

    Process {
        id: run
        command: ["timeout", "20", "sh", "-c", root.entry.command ?? ""]
        stdout: StdioCollector {
            id: output
        }
    }
    Timer {
        interval: Math.max(5, root.entry.every ?? 60) * 1000
        running: !!root.entry.command
        repeat: true
        triggeredOnStart: true
        onTriggered: run.running = true
    }
}

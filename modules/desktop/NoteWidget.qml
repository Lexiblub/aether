import Quickshell.Io
import QtQuick
import qs.services
import qs.widgets

/** The note that you changed last. A click opens it. */
StyledText {
    id: root
    property var entry: ({})
    readonly property string name: Notes.list[0]?.name ?? ""

    width: 260
    text: file.loaded ? file.text().trim().slice(0, 900) : "No notes yet"
    wrapMode: Text.Wrap
    elide: Text.ElideRight
    maximumLineCount: 14

    Component.onCompleted: Notes.refresh()

    FileView {
        id: file
        path: root.name ? `${Notes.folder}/${root.name}` : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
    TapHandler {
        onTapped: {
            if (root.name)
                Notes.open(root.name);
            Visibilities.open("dashboard", "notes");
        }
    }
}

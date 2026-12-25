import QtQuick
import QtQuick.Dialogs

/** Asks for a file: picker.choose("Send a picture", ["Pictures (*.png *.jpg)"], file => ...) */
Loader {
    id: root

    property var done: null
    property string title: ""
    property var filters: []
    property bool folder: false

    function choose(what: string, kinds, then): void {
        title = what;
        filters = kinds;
        folder = false;
        done = then;
        active = true;
    }

    function chooseFolder(what: string, then): void {
        title = what;
        folder = true;
        done = then;
        active = true;
    }

    function finish(url): void {
        const then = done;
        done = null;
        if (url && then)
            then(decodeURIComponent(`${url}`.replace(/^file:\/\//, "")));
        Qt.callLater(() => root.active = false);
    }

    active: false
    visible: false
    sourceComponent: folder ? folders : files

    Component {
        id: files
        FileDialog {
            title: root.title
            nameFilters: [...root.filters, "All files (*)"]
            onAccepted: root.finish(selectedFile)
            onRejected: root.finish("")
            Component.onCompleted: open()
        }
    }
    Component {
        id: folders
        FolderDialog {
            title: root.title
            onAccepted: root.finish(selectedFolder)
            onRejected: root.finish("")
            Component.onCompleted: open()
        }
    }
}

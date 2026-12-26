import QtQuick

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
        open(then);
    }

    function chooseFolder(what: string, then): void {
        title = what;
        folder = true;
        open(then);
    }

    function open(then): void {
        active = false;     // it can still be there, behind another window
        done = then;
        Qt.callLater(() => root.active = true);
    }

    function finish(path: string): void {
        const then = done;
        done = null;
        if (path && then)
            then(path);
        Qt.callLater(() => root.active = false);
    }

    active: false
    visible: false
    sourceComponent: FileWindow {
        what: root.title
        kinds: root.filters
        folderOnly: root.folder
        onFinished: path => root.finish(path)
    }
}

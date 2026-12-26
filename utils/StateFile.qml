import Quickshell.Io
import QtQuick

/** Remembers one value in ~/.local/state/aether/<name>.json, such as your timers. */
FileView {
    id: root

    required property string name
    property var value                  // what it is as long as there is no file

    path: `${Paths.state}/${name}.json`
    blockLoading: true
    atomicWrites: true
    printErrors: false

    function save(next): void {
        value = next;
        setText(JSON.stringify(next));
    }

    Component.onCompleted: {
        try {
            value = JSON.parse(text());
        } catch (e) {}
    }
}

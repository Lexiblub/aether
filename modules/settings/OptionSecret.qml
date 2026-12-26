import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.utils
import qs.widgets

/** A password or a key. It goes into the keyring of the system, never into a file. */
ColumnLayout {
    id: root

    property string label: "Password"
    property string name: ""            // how the keyring calls it, see scripts/secret.sh
    property string placeholder: ""
    property bool kept: false           // there is one
    property bool suggest: false        // offer to make one up
    property string problem: ""

    signal changed()

    property bool readable: false

    function look(): void {
        looker.running = false;
        looker.running = name !== "";
        kept = false;
    }
    function keep(): void {
        if (field.text === "" || name === "")
            return;
        keeper.stdinEnabled = true;
        keeper.running = true;
    }

    Layout.fillWidth: true
    spacing: Appearance.padding.small
    onNameChanged: look()
    Component.onCompleted: look()

    Process {
        id: looker
        command: [`${Paths.scripts}/secret.sh`, "has", root.name]
        onExited: code => root.kept = code === 0
    }
    Process {
        id: keeper
        command: [`${Paths.scripts}/secret.sh`, "set", root.name]
        onStarted: {
            write(field.text);
            stdinEnabled = false;
        }
        onExited: code => {
            root.kept = code === 0;
            root.problem = code === 0 ? "" : code === 127 ? "Needs the package libsecret" : "The keyring does not answer. It needs a program such as gnome-keyring";
            if (code === 0) {
                field.clear();
                root.readable = false;
                root.changed();
            }
        }
    }
    Process {
        id: forgetter
        command: [`${Paths.scripts}/secret.sh`, "del", root.name]
        onExited: {
            root.look();
            root.changed();
        }
    }

    Process {
        id: inventor
        // No letters and digits that look alike
        command: ["sh", "-c", "tr -dc 'abcdefghjkmnpqrstuvwxyz23456789' </dev/urandom | head -c 20 | sed 's/...../&-/g; s/-$//'"]
        stdout: StdioCollector {
            onStreamFinished: {
                field.text = text.trim();
                root.readable = true;
            }
        }
    }

    StyledText {
        text: root.label
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: Appearance.padding.small

        StyledTextField {
            id: field
            Layout.fillWidth: true
            echoMode: root.readable ? TextInput.Normal : TextInput.Password
            placeholderText: root.kept ? "It is in the keyring" : root.placeholder
            onAccepted: root.keep()
        }
        TextButton {
            visible: root.suggest && !root.kept && field.text === ""
            text: "Make one up"
            onClicked: inventor.running = true
        }
        IconButton {
            visible: field.text !== ""
            icon: root.readable ? "visibility_off" : "visibility"
            onClicked: root.readable = !root.readable
        }
        TextButton {
            visible: field.text !== ""
            kind: "filled"
            text: "Keep it"
            enabled: !keeper.running
            onClicked: root.keep()
        }
        IconButton {
            visible: root.kept && field.text === ""
            icon: "delete"
            onClicked: forgetter.running = true
            Hint { text: "Forget it" }
        }
    }
    StyledText {
        Layout.fillWidth: true
        visible: root.problem !== ""
        text: root.problem
        wrapMode: Text.Wrap
        font.pixelSize: Appearance.font.small
        color: Theme.error
    }
}

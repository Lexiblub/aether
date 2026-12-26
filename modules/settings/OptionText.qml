import QtQuick
import QtQuick.Layouts
import qs.config
import qs.utils
import qs.widgets

ColumnLayout {
    id: root
    opacity: enabled ? 1 : 0.4

    property string label: ""
    property string value: ""
    property string placeholder: ""
    property bool folder: false         // it is the path of a folder, so there is a button to choose one
    property var files: []              // it is the path of a file: ["Sounds (*.mp3 *.ogg)"]

    signal edited(string value)

    Layout.fillWidth: true
    spacing: Appearance.padding.small

    StyledText {
        text: root.label
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Appearance.padding.small

        StyledTextField {
            Layout.fillWidth: true
            text: root.value
            placeholderText: root.placeholder
            onEditingFinished: root.edited(text)
        }
        IconButton {
            visible: root.folder || root.files.length > 0
            icon: "folder_open"
            onClicked: {
                const done = path => root.edited(Paths.shortenHome(path));
                root.folder ? picker.chooseFolder(root.label, done) : picker.choose(root.label, root.files, done);
            }
            FilePicker {
                id: picker
            }
        }
    }
}

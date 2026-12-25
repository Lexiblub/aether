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
            visible: root.folder
            icon: "folder_open"
            onClicked: picker.chooseFolder(root.label, path => root.edited(Paths.shortenHome(path)))
            FilePicker {
                id: picker
            }
        }
    }
}

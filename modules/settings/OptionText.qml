import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

ColumnLayout {
    id: root

    property string label: ""
    property string value: ""
    property string placeholder: ""

    signal edited(string value)

    Layout.fillWidth: true
    spacing: Appearance.padding.small

    StyledText {
        text: root.label
    }

    StyledTextField {
        Layout.fillWidth: true
        text: root.value
        placeholderText: root.placeholder
        onEditingFinished: root.edited(text)
    }
}

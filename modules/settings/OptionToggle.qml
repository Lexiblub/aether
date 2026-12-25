import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

RowLayout {
    id: root
    opacity: enabled ? 1 : 0.4

    property string label: ""
    property string desc: ""
    property bool checked: false

    signal toggled(bool value)

    Layout.fillWidth: true
    spacing: Appearance.padding.normal

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0

        StyledText {
            Layout.fillWidth: true
            text: root.label
        }
        StyledText {
            Layout.fillWidth: true
            visible: root.desc.length > 0
            text: root.desc
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.font.small
            color: Theme.overSurfaceVariant
        }
    }

    StyledSwitch {
        checked: root.checked
        onClicked: root.toggled(checked)
    }
}

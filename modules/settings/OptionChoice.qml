import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

ColumnLayout {
    id: root
    opacity: enabled ? 1 : 0.4

    property string label: ""
    property string desc: ""
    property list<string> options: []
    property var names: ({})            // how to show them, if that is different: { "": "Off" }
    property string current: ""

    signal selected(string value)

    Layout.fillWidth: true
    spacing: Appearance.padding.small

    StyledText {
        visible: root.label.length > 0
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

    Flow {
        Layout.fillWidth: true
        spacing: Appearance.padding.small

        Repeater {
            model: root.options

            StyledRect {
                id: chip

                required property string modelData
                readonly property bool active: root.current === modelData

                implicitWidth: chipText.implicitWidth + Appearance.padding.large * 2
                implicitHeight: 32
                radius: Appearance.rounding.full
                color: active ? Theme.primaryContainer : Theme.surfaceContainerHigh
                border.width: active ? 0 : 1
                border.color: Theme.outlineVariant

                StyledText {
                    id: chipText
                    anchors.centerIn: parent
                    text: root.names[chip.modelData] ?? chip.modelData
                    font.pixelSize: Appearance.font.small
                    color: chip.active ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
                }

                StateLayer {
                    onClicked: root.selected(chip.modelData)
                }
            }
        }
    }
}

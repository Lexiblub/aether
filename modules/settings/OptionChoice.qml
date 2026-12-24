import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

ColumnLayout {
    id: root

    property string label: ""
    property list<string> options: []
    property string current: ""

    signal selected(string value)

    Layout.fillWidth: true
    spacing: Appearance.padding.small

    StyledText {
        visible: root.label.length > 0
        text: root.label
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
                    text: chip.modelData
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

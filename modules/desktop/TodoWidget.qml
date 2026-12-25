import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

ColumnLayout {
    id: root
    property var entry: ({})
    readonly property var open: Todo.list.map((t, index) => Object.assign({ index }, t)).filter(t => !t.done)

    spacing: Appearance.padding.small

    StyledText {
        Layout.preferredWidth: 260
        text: root.open.length ? "To do" : "Everything is done"
        font.weight: 600
        color: Theme.primary
    }
    Repeater {
        model: root.open.slice(0, 7)

        RowLayout {
            id: row
            required property var modelData
            spacing: Appearance.padding.normal

            MaterialIcon {
                text: "radio_button_unchecked"
                font.pixelSize: Appearance.font.large
                color: Theme.overSurfaceVariant
                TapHandler {
                    onTapped: Todo.toggle(row.modelData.index)
                }
            }
            StyledText {
                Layout.preferredWidth: 230
                text: row.modelData.text
            }
        }
    }
    StyledText {
        visible: root.open.length > 7
        text: `and ${root.open.length - 7} more`
        font.pixelSize: Appearance.font.small
        color: Theme.overSurfaceVariant
        TapHandler {
            onTapped: Visibilities.open("dashboard", "")
        }
    }
}

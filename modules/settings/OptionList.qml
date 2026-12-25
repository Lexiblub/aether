import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

/** A list to add to, edit and delete from. Every item has the same few text fields. */
ColumnLayout {
    id: root

    property string label: ""
    property var items: []
    property var fields: []         // { key, placeholder, part: how much of the width }

    signal edited(var list)

    function change(index: int, key: string, value: string): void {
        if ((items[index]?.[key] ?? "") !== value)
            edited(items.map((item, i) => i === index ? Object.assign({}, item, { [key]: value }) : item));
    }

    Layout.fillWidth: true
    spacing: Appearance.padding.small

    Repeater {
        model: root.items.length

        RowLayout {
            id: row
            required property int index

            Layout.fillWidth: true
            spacing: Appearance.padding.small

            Repeater {
                model: root.fields

                StyledTextField {
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1000 * (modelData.part ?? 1)
                    text: root.items[row.index]?.[modelData.key] ?? ""
                    placeholderText: modelData.placeholder
                    onEditingFinished: root.change(row.index, modelData.key, text)
                }
            }

            IconButton {
                icon: "delete"
                onClicked: root.edited(root.items.filter((item, i) => i !== row.index))
            }
        }
    }

    TextButton {
        text: "Add"
        icon: "add"
        onClicked: root.edited([...root.items, Object.fromEntries(root.fields.map(f => [f.key, ""]))])
    }
}

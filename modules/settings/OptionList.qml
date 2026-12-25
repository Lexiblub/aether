import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

/** A list to add to, edit and delete from. Every item has the same few fields. */
ColumnLayout {
    id: root

    property string label: ""
    property var items: []
    property var fields: []         // { key, placeholder, part: how much of the width, number, choices: [{ name, value }] }

    signal edited(var list)

    function change(index: int, key: string, value): void {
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

                Loader {
                    id: slot
                    required property var modelData
                    readonly property string value: root.items[row.index]?.[modelData.key] ?? ""

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1000 * (modelData.part ?? 1)
                    sourceComponent: modelData.choices ? chooser : typed

                    Component {
                        id: typed
                        StyledTextField {
                            text: slot.value
                            placeholderText: slot.modelData.placeholder
                            onEditingFinished: root.change(row.index, slot.modelData.key, slot.modelData.number ? parseFloat(text) || 0 : text)
                        }
                    }
                    Component {
                        id: chooser
                        TextButton {
                            id: button
                            text: slot.modelData.choices.find(c => c.value === slot.value)?.name ?? slot.modelData.placeholder
                            icon: "arrow_drop_down"
                            onClicked: menu.opened ? menu.close() : menu.open(button, slot.modelData.choices.map(c => ({
                                name: c.name, checked: c.value === slot.value, run: () => root.change(row.index, slot.modelData.key, c.value)
                            })))
                        }
                    }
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
        onClicked: root.edited([...root.items, {}])
    }

    ContextMenu {
        id: menu
        side: Edges.Bottom
    }
}

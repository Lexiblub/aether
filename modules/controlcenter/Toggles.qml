import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** The tiles. While you edit, a click takes one away and dragging puts it elsewhere. */
ColumnLayout {
    id: root

    property string expanded: ""
    property bool editing: false
    signal toggleExpand(string which)

    spacing: Appearance.padding.small

    GridLayout {
        id: grid
        Layout.fillWidth: true
        columns: 2
        columnSpacing: Appearance.padding.small
        rowSpacing: Appearance.padding.small
        uniformCellWidths: true

        Repeater {
            model: ScriptModel {
                values: Tiles.shown.map(t => t.id)
            }

            Item {
                id: slot

                required property string modelData
                required property int index
                readonly property var tile: Tiles.find(modelData)

                Layout.fillWidth: true
                // The last one takes the whole row if it is alone there
                Layout.columnSpan: index === Tiles.shown.length - 1 && index % 2 === 0 && !root.editing ? 2 : 1
                implicitHeight: 64

                ToggleTile {
                    id: face

                    readonly property string tileId: slot.modelData

                    width: slot.width
                    height: slot.height
                    z: grip.drag.active ? 10 : 0
                    opacity: grip.drag.active ? 0.8 : 1
                    Drag.active: grip.drag.active
                    Drag.source: face
                    Drag.hotSpot.x: width / 2
                    Drag.hotSpot.y: height / 2

                    icon: slot.tile.icon()
                    label: slot.tile.label ? slot.tile.label() : slot.tile.name
                    sublabel: root.editing ? "Click to remove" : slot.tile.sub()
                    checked: !root.editing && slot.tile.on()
                    expandable: !!slot.tile.page && !root.editing
                    expanded: root.expanded === slot.tile.page
                    onToggled: slot.tile.run()
                    onExpandClicked: root.toggleExpand(slot.tile.page)

                    MouseArea {
                        id: grip
                        anchors.fill: parent
                        enabled: root.editing
                        visible: root.editing
                        cursorShape: Qt.OpenHandCursor
                        drag.target: face
                        drag.threshold: 6
                        onReleased: {
                            face.Drag.drop();
                            face.x = 0;
                            face.y = 0;
                        }
                        onClicked: Tiles.remove(slot.modelData)
                    }
                }

                DropArea {
                    anchors.fill: parent
                    onDropped: event => {
                        const id = event.source.tileId;
                        if (id && id !== slot.modelData)
                            Tiles.move(id, slot.modelData);
                    }
                }
            }
        }
    }

    StyledText {
        visible: root.editing && Tiles.others.length > 0
        text: "Click to add"
        font.pixelSize: Appearance.font.small
        color: Theme.overSurfaceVariant
    }

    Flow {
        Layout.fillWidth: true
        visible: root.editing
        spacing: Appearance.padding.small

        Repeater {
            model: root.editing ? Tiles.others : []

            TextButton {
                required property var modelData
                icon: modelData.icon()
                text: modelData.name
                onClicked: Tiles.add(modelData.id)
            }
        }
    }
}

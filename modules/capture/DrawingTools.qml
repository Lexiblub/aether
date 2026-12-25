import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

/** Pens, colors and sizes for a Drawing. */
Flow {
    id: root

    required property Drawing drawing
    property bool onScreen: false       // on the screen there is no picture to cut or to hide
    property real unit: 1               // how large one step of thickness is in the picture

    readonly property list<var> tools: [
        { id: "arrow", icon: "arrow_outward", name: "Arrow", key: "A" },
        { id: "pen", icon: "edit", name: "Pen", key: "P" },
        { id: "marker", icon: "ink_highlighter", name: "Marker", key: "M" },
        { id: "line", icon: "horizontal_rule", name: "Line", key: "L" },
        { id: "box", icon: "crop_square", name: "Box", key: "B" },
        { id: "ellipse", icon: "circle", name: "Circle", key: "O" },
        { id: "text", icon: "title", name: "Text", key: "T" },
        { id: "number", icon: "counter_1", name: "Numbers", key: "N" },
        { id: "block", icon: "square", name: "Black out. Nobody can bring it back", key: "K", picture: true, fill: 1 },
        { id: "hide", icon: "blur_on", name: "Blur. Not safe for passwords: black them out", key: "H", picture: true },
        { id: "crop", icon: "crop", name: "Cut", key: "C", picture: true },
        { id: "move", icon: "open_with", name: "Move, or remove with Delete", key: "V" }
    ].filter(t => !onScreen || !t.picture)
    readonly property list<string> colors: ["#e5484d", "#f5a524", "#ffe03a", "#30a46c", "#0091ff", "#8e4ec6", "#ffffff", "#111111"]
    property int size: 2                // 1, 2 or 3

    function keyPressed(event): bool {
        const tool = tools.find(t => t.key === event.text.toUpperCase());
        if (event.modifiers & Qt.ControlModifier) {
            if (event.key === Qt.Key_Z)
                event.modifiers & Qt.ShiftModifier ? drawing.redo() : drawing.undo();
            else if (event.key === Qt.Key_Y)
                drawing.redo();
            else
                return false;
        } else if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) {
            drawing.removeChosen();
        } else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_8) {
            choose(colors[event.key - Qt.Key_1]);
        } else if (tool) {
            pick(tool.id);
        } else {
            return false;
        }
        return true;
    }

    function pick(tool: string): void {
        drawing.finish();
        drawing.tool = tool;
        if (tool === "block")
            choose("#111111");
    }

    function choose(color: string): void {
        drawing.ink = color;
    }

    Binding {
        target: root.drawing
        property: "thickness"
        value: [2.5, 5, 9][root.size - 1] * root.unit
    }

    spacing: 2

    Repeater {
        model: root.tools

        IconButton {
            id: button
            required property var modelData
            active: root.drawing.tool === modelData.id
            icon: modelData.icon
            iconSize: Appearance.font.large
            fill: modelData.fill ?? 0
            onClicked: root.pick(modelData.id)

            Hint {
                text: `${button.modelData.name}  (${button.modelData.key})`
            }
        }
    }

    Item {
        width: 10
        height: 1
    }

    Repeater {
        model: root.colors

        Item {
            id: dot
            required property string modelData
            width: 28
            height: 40

            Rectangle {
                anchors.centerIn: parent
                width: root.drawing.ink.toString() === dot.modelData ? 24 : 18
                height: width
                radius: width / 2
                color: dot.modelData
                border.width: 2
                border.color: root.drawing.ink.toString() === dot.modelData ? Theme.primary : Theme.outlineVariant
            }
            TapHandler {
                onTapped: root.choose(dot.modelData)
            }
        }
    }

    Item {
        width: 10
        height: 1
    }

    Repeater {
        model: 3

        IconButton {
            id: thick
            required property int index
            active: root.size === index + 1
            icon: "circle"
            fill: 1
            implicitHeight: 40
            iconSize: 8 + index * 5
            onClicked: root.size = index + 1
        }
    }

    Item {
        width: 10
        height: 1
    }

    IconButton {
        icon: "undo"
        iconSize: Appearance.font.large
        enabled: root.drawing.marks.length > 0
        opacity: enabled ? 1 : 0.4
        onClicked: root.drawing.undo()
    }
    IconButton {
        icon: "redo"
        iconSize: Appearance.font.large
        enabled: root.drawing.undone.length > 0
        opacity: enabled ? 1 : 0.4
        onClicked: root.drawing.redo()
    }
}

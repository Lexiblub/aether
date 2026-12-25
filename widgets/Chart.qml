import QtQuick
import QtQuick.Shapes
import qs.config

/** A line over time, the newest value on the right. A second one if there are two of a kind. */
Item {
    id: root

    property var values: []
    property var others: []             // the second line
    property int length: 60
    property real highest: 0            // 0: as high as the values
    property color color: Theme.primary
    property color otherColor: Theme.tertiary
    property var format: v => `${v}`    // for the label under the pointer
    property real seconds: 2            // between two values
    property var when: i => `${Math.round((values.length - 1 - i) * seconds)} s ago`
    property var strip: []              // true where a thin band below the line marks something

    readonly property real ceiling: highest || Math.max(1, ...values, ...others) * 1.1
    readonly property real step: width / Math.max(1, length - 1)

    /** One line for each part without a gap. null is a gap. */
    function lines(list, closed: bool): var {
        const start = length - list.length, parts = [];
        let part = [];
        for (let i = 0; i <= list.length; i++) {
            if (i < list.length && list[i] !== null) {
                part.push(Qt.point((start + i) * step, height - 1 - Math.min(1, list[i] / ceiling) * (height - 3)));
            } else {
                if (part.length > 1)
                    parts.push(closed ? [Qt.point(part[0].x, height), ...part, Qt.point(part[part.length - 1].x, height)] : part);
                part = [];
            }
        }
        return parts;
    }

    /** Where the strip is: [from, to] in values. */
    readonly property var bands: {
        const found = [];
        strip.forEach((on, i) => {
            const last = found[found.length - 1];
            if (on && last?.[1] === i - 1)
                last[1] = i;
            else if (on)
                found.push([i, i]);
        });
        return found;
    }

    implicitHeight: 60

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Theme.outlineVariant
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: -1
            fillColor: Theme.alpha(root.color, 0.12)
            PathMultiline {
                paths: root.others.length ? [] : root.lines(root.values, true)
            }
        }
        ShapePath {
            strokeWidth: 2
            strokeColor: root.color
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            capStyle: ShapePath.RoundCap
            PathMultiline {
                paths: root.lines(root.values, false)
            }
        }
        ShapePath {
            strokeWidth: root.others.length ? 2 : -1
            strokeColor: root.otherColor
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            capStyle: ShapePath.RoundCap
            PathMultiline {
                paths: root.lines(root.others, false)
            }
        }
    }

    Repeater {
        model: root.bands

        Rectangle {
            required property var modelData
            x: (root.length - root.strip.length + modelData[0]) * root.step
            y: root.height + 3
            width: Math.max(2, (modelData[1] - modelData[0]) * root.step)
            height: 3
            radius: 1.5
            color: root.otherColor
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        readonly property int at: containsMouse ? Math.round(mouseX / root.step) - (root.length - root.values.length) : -1
        readonly property bool found: at >= 0 && at < root.values.length && root.values[at] !== null
    }
    Rectangle {
        visible: mouse.found
        x: Math.round(mouse.mouseX / root.step) * root.step
        width: 1
        height: parent.height
        color: Theme.outline
    }
    StyledRect {
        visible: mouse.found
        x: Math.max(0, Math.min(root.width - width, mouse.mouseX - width / 2))
        y: -height - 2
        z: 5
        width: label.implicitWidth + 12
        height: 20
        radius: 6
        color: Theme.surfaceContainerHighest

        StyledText {
            id: label
            anchors.centerIn: parent
            font.pixelSize: Appearance.font.small
            text: mouse.found ? `${root.format(root.values[mouse.at])}${root.others.length ? `  /  ${root.format(root.others[mouse.at] ?? 0)}` : ""}   ${root.when(mouse.at)}` : ""
        }
    }
}

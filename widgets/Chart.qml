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

    readonly property real ceiling: highest || Math.max(1, ...values, ...others) * 1.1
    readonly property real step: width / Math.max(1, length - 1)

    function line(list, closed: bool): var {
        if (list.length < 2)
            return [];
        const start = length - list.length;
        const points = list.map((v, i) => Qt.point((start + i) * step, height - 1 - Math.min(1, v / ceiling) * (height - 3)));
        return closed ? [Qt.point(points[0].x, height), ...points, Qt.point(points[points.length - 1].x, height)] : points;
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
            PathPolyline {
                path: root.others.length ? [] : root.line(root.values, true)
            }
        }
        ShapePath {
            strokeWidth: 2
            strokeColor: root.color
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            capStyle: ShapePath.RoundCap
            PathPolyline {
                path: root.line(root.values, false)
            }
        }
        ShapePath {
            strokeWidth: root.others.length ? 2 : -1
            strokeColor: root.otherColor
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            capStyle: ShapePath.RoundCap
            PathPolyline {
                path: root.line(root.others, false)
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        readonly property int at: containsMouse ? Math.round(mouseX / root.step) - (root.length - root.values.length) : -1
        readonly property bool found: at >= 0 && at < root.values.length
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
            text: mouse.found ? `${root.format(root.values[mouse.at])}${root.others.length ? `  /  ${root.format(root.others[mouse.at] ?? 0)}` : ""}   ${Math.round((root.values.length - 1 - mouse.at) * root.seconds)} s ago` : ""
        }
    }
}

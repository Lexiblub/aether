import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

/** One name: what it is, how it went today, what it costs. */
RowLayout {
    id: root
    required property var main
    required property var one
    readonly property bool up: main.change(one) >= 0
    readonly property color tint: isNaN(one.price) ? Theme.outline : up ? Theme.primary : Theme.error

    Layout.fillWidth: true
    spacing: Appearance.padding.normal

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0
        StyledText {
            Layout.fillWidth: true
            text: root.one.name
            elide: Text.ElideRight
        }
        StyledText {
            text: root.one.symbol
            color: Theme.overSurfaceVariant
            font.pixelSize: Appearance.font.small
        }
    }
    Canvas {
        // How it went today. The dashed line is where it was yesterday
        implicitWidth: 84
        implicitHeight: 28
        visible: root.one.points.length > 1
        readonly property var look: [root.one, root.tint]
        onLookChanged: requestPaint()
        onPaint: {
            const c = getContext("2d"), p = root.one.points, all = [...p, root.one.before];
            const low = Math.min(...all), high = Math.max(...all), y = v => height - 2 - (high > low ? (v - low) / (high - low) : 0.5) * (height - 4);
            c.reset();
            c.lineWidth = 1;
            c.strokeStyle = Theme.outlineVariant;
            c.setLineDash([3, 3]);
            c.beginPath();
            c.moveTo(0, y(root.one.before));
            c.lineTo(width, y(root.one.before));
            c.stroke();
            c.setLineDash([]);
            c.lineWidth = 2;
            c.lineJoin = "round";
            c.strokeStyle = root.tint;
            c.beginPath();
            p.forEach((v, i) => i ? c.lineTo(i / (p.length - 1) * width, y(v)) : c.moveTo(0, y(v)));
            c.stroke();
        }
    }
    ColumnLayout {
        Layout.minimumWidth: 86
        spacing: 0
        StyledText {
            Layout.alignment: Qt.AlignRight
            text: root.main.money(root.one)
            font.weight: 600
        }
        RowLayout {
            Layout.alignment: Qt.AlignRight
            visible: !isNaN(root.one.price)
            spacing: 2
            MaterialIcon {
                text: root.up ? "arrow_drop_up" : "arrow_drop_down"
                font.pixelSize: Appearance.font.normal
                color: root.tint
            }
            StyledText {
                text: root.main.percent(root.one)
                color: Theme.overSurfaceVariant
                font.pixelSize: Appearance.font.small
            }
        }
    }
}

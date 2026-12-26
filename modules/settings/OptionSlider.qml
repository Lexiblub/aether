import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

ColumnLayout {
    id: root
    opacity: enabled ? 1 : 0.4

    property string label: ""
    property string desc: ""
    property real value: 0
    property real from: 0
    property real to: 1
    property real stepSize: 0.05
    property var fmt: v => `${Math.round(v * 100)}%`

    signal moved(real value)

    Layout.fillWidth: true
    spacing: 2

    RowLayout {
        Layout.fillWidth: true

        StyledText {
            Layout.fillWidth: true
            text: root.label
        }
        StyledText {
            text: root.fmt(root.value)
            color: Theme.overSurfaceVariant
            font.pixelSize: Appearance.font.small
        }
    }

    StyledText {
        Layout.fillWidth: true
        visible: root.desc !== ""
        text: root.desc
        wrapMode: Text.Wrap
        font.pixelSize: Appearance.font.small
        color: Theme.overSurfaceVariant
    }
    StyledSlider {
        Layout.fillWidth: true
        implicitHeight: 24
        from: root.from
        to: root.to
        stepSize: root.stepSize
        value: root.value
        onMoved: root.moved(value)
    }
}

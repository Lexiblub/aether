import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

ColumnLayout {
    id: root

    property string title: ""
    default property alias content: inner.data

    Layout.fillWidth: true
    spacing: Appearance.padding.small

    StyledText {
        visible: root.title.length > 0
        text: root.title
        font.weight: 600
        color: Theme.primary
        font.pixelSize: Appearance.font.small
    }

    StyledRect {
        Layout.fillWidth: true
        implicitHeight: inner.implicitHeight + Appearance.padding.large * 2
        radius: Appearance.rounding.large
        color: Theme.surfaceContainer

        ColumnLayout {
            id: inner
            anchors.fill: parent
            anchors.margins: Appearance.padding.large
            spacing: Appearance.padding.normal
        }
    }
}

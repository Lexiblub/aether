import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

StyledRect {
    id: root

    property var notif

    implicitHeight: row.implicitHeight + Appearance.padding.normal * 2
    radius: Appearance.rounding.normal
    color: Theme.surfaceContainerLow

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.margins: Appearance.padding.normal
        spacing: Appearance.padding.normal

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            StyledText {
                Layout.fillWidth: true
                text: `${root.notif?.appName ?? ""} · ${root.notif?.summary ?? ""}`
                font.pixelSize: Appearance.font.small
                font.weight: 600
            }

            StyledText {
                Layout.fillWidth: true
                visible: text.length > 0
                text: Notifs.body(root.notif)
                textFormat: Text.StyledText
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
                maximumLineCount: 2
                wrapMode: Text.Wrap
            }
        }

        IconButton {
            icon: "close"
            iconSize: Appearance.font.normal
            onClicked: root.notif?.dismiss()
        }
    }
}

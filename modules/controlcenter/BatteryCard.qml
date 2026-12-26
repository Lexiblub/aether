import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

StyledRect {
    id: root

    property bool expanded: false
    signal clicked()

    readonly property color accent: Battery.low ? Theme.error : Theme.primary

    implicitHeight: 64
    radius: Appearance.rounding.large
    color: Theme.raised(Theme.surfaceContainerHigh)

    StateLayer {
        onClicked: root.clicked()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Appearance.padding.large
        anchors.rightMargin: Appearance.padding.large
        spacing: Appearance.padding.normal

        MaterialIcon {
            text: Icons.battery(Battery.percentage, Battery.charging)
            color: root.accent
            fill: 1
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            StyledText {
                text: `${Battery.percent}%`
                font.weight: 600
                color: Battery.low ? Theme.error : Theme.overSurface
            }

            StyledText {
                Layout.fillWidth: true
                text: Battery.status
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
        }

        ColumnLayout {
            spacing: 0

            StyledText {
                Layout.alignment: Qt.AlignRight
                visible: Battery.watts >= 0.1
                text: `${Battery.charging ? "+" : "−"}${Battery.watts.toFixed(1)} W`
                font.pixelSize: Appearance.font.small
            }

            StyledText {
                Layout.alignment: Qt.AlignRight
                visible: Battery.health !== ""
                text: `Health ${Battery.health}`
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
        }

        MaterialIcon {
            text: root.expanded ? "expand_less" : "expand_more"
            font.pixelSize: Appearance.font.large
            color: Theme.overSurfaceVariant
        }
    }
}

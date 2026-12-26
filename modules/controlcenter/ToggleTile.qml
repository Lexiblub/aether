import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

StyledRect {
    id: root

    property alias icon: ic.text
    property string label: ""
    property string sublabel: ""
    property bool checked: false
    property bool expandable: false
    property bool expanded: false

    signal toggled()
    signal expandClicked()

    implicitHeight: 64
    radius: Appearance.rounding.large
    color: checked ? Theme.primaryContainer : Theme.raised(Theme.surfaceContainerHigh)

    // Below the RowLayout so the chevron IconButton stays clickable
    StateLayer {
        layerColor: root.checked ? Theme.overPrimaryContainer : Theme.overSurface
        onClicked: root.toggled()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Appearance.padding.large
        anchors.rightMargin: Appearance.padding.normal
        spacing: Appearance.padding.normal

        MaterialIcon {
            id: ic
            fill: root.checked ? 1 : 0
            color: root.checked ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            StyledText {
                Layout.fillWidth: true
                text: root.label
                font.weight: 600
                color: root.checked ? Theme.overPrimaryContainer : Theme.overSurface
            }

            StyledText {
                Layout.fillWidth: true
                text: root.sublabel
                font.pixelSize: Appearance.font.small
                color: root.checked ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
                opacity: 0.8
            }
        }

        IconButton {
            visible: root.expandable
            icon: root.expanded ? "expand_less" : "chevron_right"
            iconSize: Appearance.font.large
            iconColor: root.checked ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
            onClicked: root.expandClicked()
        }
    }
}

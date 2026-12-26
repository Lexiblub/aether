import QtQuick
import QtQuick.Layouts
import qs.config

StyledRect {
    id: root

    property alias text: label.text
    property alias icon: symbol.text
    property string kind: "tonal"       // filled | tonal | plain | danger
    readonly property string look: enabled || kind !== "filled" ? kind : "tonal"    // faded, its dark text could not be read
    readonly property color content: ({ filled: Theme.overPrimary, tonal: Theme.overSecondaryContainer, plain: Theme.primary, danger: Theme.error })[look]

    signal clicked()

    implicitWidth: row.implicitWidth + Appearance.padding.large * 2
    implicitHeight: 36
    radius: Appearance.rounding.full
    opacity: enabled ? 1 : 0.4
    color: ({ filled: Theme.primary, tonal: Theme.secondaryContainer, plain: "transparent", danger: Theme.alpha(Theme.error, 0.15) })[look]

    RowLayout {
        id: row
        anchors.centerIn: parent
        width: Math.min(implicitWidth, parent.width - Appearance.padding.normal)
        spacing: Appearance.padding.small

        MaterialIcon {
            id: symbol
            visible: text !== ""
            font.pixelSize: Appearance.font.large
            color: root.content
        }
        StyledText {
            id: label
            visible: text !== ""
            Layout.fillWidth: true
            font.pixelSize: Appearance.font.small
            color: root.content
        }
    }

    StateLayer {
        layerColor: root.content
        onClicked: root.clicked()
    }
}

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

/** A symbol in the bar, and a few letters below or beside it. */
BarItem {
    id: root

    property alias icon: symbol.text
    property string text: ""
    property color color: Theme.overSurfaceVariant
    property real fill: 0
    property bool filled: false         // stands out

    signal clicked()
    signal rightClicked()
    signal middleClicked()

    implicitWidth: vertical ? 34 : Math.max(30, row.implicitWidth + Appearance.padding.small * 2)
    implicitHeight: vertical ? Math.max(30, row.implicitHeight + Appearance.padding.small) : 30

    StyledRect {
        anchors.fill: parent
        radius: Appearance.rounding.small
        color: root.filled ? Theme.secondaryContainer : "transparent"
    }

    GridLayout {
        id: row
        anchors.centerIn: parent
        columns: root.vertical ? 1 : -1
        rows: root.vertical ? -1 : 1
        columnSpacing: 4
        rowSpacing: 0

        MaterialIcon {
            id: symbol
            Layout.alignment: Qt.AlignCenter
            visible: text !== ""
            font.pixelSize: Appearance.font.large
            fill: root.fill
            color: root.color
        }
        StyledText {
            Layout.alignment: Qt.AlignCenter
            Layout.maximumWidth: root.vertical ? 38 : 260
            visible: text !== ""
            text: root.text
            font.pixelSize: Appearance.font.small
            font.weight: 600
            color: root.color
        }
    }

    StateLayer {
        radius: Appearance.rounding.small
        buttons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: root.clicked()
        onRightClicked: root.rightClicked()
        onMiddleClicked: root.middleClicked()
    }
}

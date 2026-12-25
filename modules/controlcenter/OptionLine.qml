import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

/** A small switch with its name, below a list in the control center. */
RowLayout {
    id: root

    property alias text: label.text
    property alias checked: button.checked

    signal toggled()

    Layout.fillWidth: true

    StyledText {
        id: label
        Layout.fillWidth: true
        font.pixelSize: Appearance.font.small
        color: Theme.overSurfaceVariant
    }
    StyledSwitch {
        id: button
        scale: 0.8
        onClicked: root.toggled()
    }
}

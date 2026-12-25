import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

/** Says that the firewall is in the way, and offers to change that. Not there if it isn't. */
RowLayout {
    property string text: "The firewall keeps others out, also those that you want here."

    visible: Firewall.blocks
    spacing: Appearance.padding.normal
    Component.onCompleted: Firewall.look()

    MaterialIcon {
        text: "local_fire_department"
        color: Theme.tertiary
    }
    StyledText {
        Layout.fillWidth: true
        text: parent.text
        wrapMode: Text.Wrap
        font.pixelSize: Appearance.font.small
        color: Theme.overSurfaceVariant
    }
    TextButton {
        enabled: !Firewall.busy
        text: "Let them in"
        onClicked: Firewall.letIn()
    }
}

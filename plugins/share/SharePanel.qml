import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

Panel {
    id: win
    required property var main

    name: "share"
    implicitWidth: 380

    ColumnLayout {
        width: parent.width
        spacing: Appearance.padding.normal

        StyledText {
            Layout.fillWidth: true
            text: win.main.what ? `Send ${win.main.what}` : "Get files from a phone"
            font.pixelSize: Appearance.font.large
            font.weight: 600
        }
        QrCode {
            Layout.alignment: Qt.AlignHCenter
            visible: win.main.address !== ""
            implicitWidth: 260
            text: win.main.address
        }
        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: win.main.problem || (win.main.address ? "Scan it with the camera of the phone. Both have to be in the same network. The address works until you stop it, or for 15 quiet minutes." : "One moment…")
            font.pixelSize: Appearance.font.small
            color: win.main.problem ? Theme.error : Theme.overSurfaceVariant
        }
        FirewallHint {
            Layout.fillWidth: true
            text: "The firewall keeps the phone out."
        }
        Repeater {
            model: win.main.log.slice(-4)
            StyledText {
                required property string modelData
                Layout.fillWidth: true
                text: `✓  ${modelData}`
                color: Theme.primary
            }
        }
        RowLayout {
            Layout.alignment: Qt.AlignRight
            TextButton {
                visible: win.main.address !== ""
                kind: "plain"
                text: "Copy the address"
                onClicked: Apps.copy(win.main.address)
            }
            TextButton {
                visible: !win.main.what && win.main.log.length > 0
                text: "Open the folder"
                onClicked: Apps.openWith(win.main.folder)
            }
            TextButton {
                kind: "filled"
                text: "Stop"
                onClicked: win.main.stop()
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

Panel {
    id: win
    required property var main

    name: "secondscreen"
    implicitWidth: 380

    ColumnLayout {
        width: parent.width
        spacing: Appearance.padding.normal

        StyledText {
            Layout.fillWidth: true
            text: win.main.extra ? "A second screen" : "This screen somewhere else"
            font.pixelSize: Appearance.font.large
            font.weight: 600
        }
        QrCode {
            Layout.alignment: Qt.AlignHCenter
            visible: win.main.address !== ""
            implicitWidth: 260
            text: win.main.link
        }
        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: win.main.problem || (win.main.address ? "Install a VNC app on the other device, such as AVNC for Android, and scan the code. In other apps, type:" : "One moment…")
            font.pixelSize: Appearance.font.small
            color: win.main.problem ? Theme.error : Theme.overSurfaceVariant
        }
        GridLayout {
            visible: win.main.address !== ""
            columns: 2
            columnSpacing: Appearance.padding.large

            component Name: StyledText { color: Theme.overSurfaceVariant }
            component Value: StyledText {
                Layout.fillWidth: true
                font.family: Appearance.font.mono
            }
            Name { text: "Address" }
            Value { text: win.main.address }
            Name { text: "User" }
            Value { text: "aether" }
            Name { text: "Password" }
            Value { text: win.main.password }
        }
        FirewallHint {
            Layout.fillWidth: true
            text: "The firewall keeps the other device out."
        }
        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: "Not every app encrypts the picture, so use this in a Wi-Fi that you trust."
            font.pixelSize: Appearance.font.small
            color: Theme.outline
        }
        RowLayout {
            Layout.alignment: Qt.AlignRight
            TextButton {
                visible: !win.main.on
                text: "Try again"
                onClicked: win.main.start(win.main.extra)
            }
            TextButton {
                kind: "filled"
                text: win.main.on ? "Stop" : "Close"
                onClicked: win.main.stop()
            }
        }
    }
}

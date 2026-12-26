import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

StyledRect {
    id: root

    implicitHeight: col.implicitHeight + Appearance.padding.large * 2
    radius: Appearance.rounding.large
    color: Theme.raised(Theme.surfaceContainerLow)

    Component.onCompleted: Vpn.refresh()

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: Appearance.padding.large
        spacing: Appearance.padding.small

        Repeater {
            model: Vpn.list

            StyledRect {
                id: row
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 40
                radius: Appearance.rounding.normal
                color: modelData.on ? Theme.primaryContainer : "transparent"

                StateLayer {
                    onClicked: Vpn.toggle(row.modelData)
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Appearance.padding.normal
                    anchors.rightMargin: Appearance.padding.normal
                    spacing: Appearance.padding.normal

                    MaterialIcon {
                        text: row.modelData.on ? "vpn_lock" : "vpn_key"
                        font.pixelSize: Appearance.font.large
                        color: row.modelData.on ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: row.modelData.name
                        color: row.modelData.on ? Theme.overPrimaryContainer : Theme.overSurface
                    }
                    StyledText {
                        text: Vpn.busy === row.modelData.id ? "One moment…" : row.modelData.on ? "On" : row.modelData.kind
                        font.pixelSize: Appearance.font.small
                        color: row.modelData.on ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
                    }
                }
            }
        }

        StyledTextField {
            Layout.fillWidth: true
            visible: Vpn.askFor !== null
            echoMode: TextInput.Password
            placeholderText: `Password for ${Vpn.askFor?.name ?? ""}`
            onVisibleChanged: {
                clear();
                if (visible)
                    forceActiveFocus();
            }
            onAccepted: Vpn.login(text)
        }

        StyledText {
            Layout.fillWidth: true
            visible: text !== ""
            text: Vpn.error || (Vpn.list.length === 0 ? "None yet. Add one in the settings under Network" : "")
            wrapMode: Text.Wrap
            color: Vpn.error ? Theme.error : Theme.overSurfaceVariant
            font.pixelSize: Appearance.font.small
        }
        TextButton {
            Layout.alignment: Qt.AlignRight
            implicitHeight: 30
            kind: "plain"
            icon: "settings"
            text: "More"
            onClicked: Visibilities.open("settings", "network")
        }
    }
}

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

/** What you can do with your phone, through KDE Connect. */
StyledRect {
    id: root

    implicitHeight: col.implicitHeight + Appearance.padding.large * 2
    radius: Appearance.rounding.large
    color: Theme.raised(Theme.surfaceContainerLow)

    Component.onCompleted: Phone.refresh()

    FilePicker {
        id: picker
    }

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: Appearance.padding.large
        spacing: Appearance.padding.normal

        Repeater {
            model: Phone.list

            ColumnLayout {
                id: row
                required property var modelData
                Layout.fillWidth: true
                spacing: Appearance.padding.small

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Appearance.padding.normal

                    MaterialIcon {
                        text: "smartphone"
                        color: row.modelData.here ? Theme.primary : Theme.overSurfaceVariant
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        StyledText {
                            Layout.fillWidth: true
                            text: row.modelData.name
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: !row.modelData.here ? "Not in this network" : !row.modelData.paired ? "New" : row.modelData.battery >= 0 ? `${row.modelData.battery}%${row.modelData.charging ? ", charging" : ""}` : "Connected"
                            font.pixelSize: Appearance.font.small
                            color: Theme.overSurfaceVariant
                        }
                    }
                    MaterialIcon {
                        visible: row.modelData.here && row.modelData.battery >= 0
                        text: Icons.battery(row.modelData.battery / 100, row.modelData.charging)
                        color: Theme.overSurfaceVariant
                    }
                    TextButton {
                        implicitHeight: 30
                        visible: row.modelData.here && !row.modelData.paired
                        text: "Pair"
                        onClicked: Phone.pair(row.modelData)
                    }
                }

                Flow {
                    Layout.fillWidth: true
                    visible: row.modelData.here && row.modelData.paired
                    spacing: Appearance.padding.small

                    Repeater {
                        model: [
                            { icon: "notifications_active", text: "Ring", run: () => Phone.ring(row.modelData) },
                            { icon: "upload_file", text: "Send a file", run: () => picker.choose(`Send to ${row.modelData.name}`, [], file => Phone.sendFile(row.modelData, file)) },
                            { icon: "content_paste_go", text: "Send what I copied", run: () => Phone.sendClipboard(row.modelData) },
                            { icon: "folder_open", text: "Its files", run: () => Phone.browse(row.modelData) },
                            ...(Plugins.mains.phonescreen ? [{ icon: "mobile_screen_share", text: "Its screen", run: () => Plugins.mains.phonescreen.start("screen") }] : [])
                        ]

                        TextButton {
                            required property var modelData
                            implicitHeight: 32
                            icon: modelData.icon
                            text: modelData.text
                            onClicked: modelData.run()
                        }
                    }
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: Phone.list.length === 0
            wrapMode: Text.Wrap
            text: Phone.installed ? "No phone yet. Install KDE Connect on it, and join the same Wi-Fi." : "Install kdeconnect here and KDE Connect on your phone to share files, the clipboard and notifications."
            font.pixelSize: Appearance.font.small
            color: Theme.overSurfaceVariant
        }
        FirewallHint {
            Layout.fillWidth: true
            text: "The firewall keeps the phone out."
        }
    }
}

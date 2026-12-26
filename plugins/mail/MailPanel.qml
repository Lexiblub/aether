import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets
import "../../utils/When.js" as When

Panel {
    id: win
    required property var main

    name: "mail"
    implicitWidth: 480

    ColumnLayout {
        width: parent.width
        spacing: Appearance.padding.normal

        RowLayout {
            Layout.fillWidth: true
            spacing: 0
            StyledText {
                Layout.fillWidth: true
                text: win.main.unread ? win.main.unread === 1 ? "One unread mail" : `${win.main.unread} unread mails` : "No unread mails"
                font.pixelSize: Appearance.font.large
                font.weight: 600
            }
            IconButton {
                visible: win.main.unread > 0
                icon: "done_all"
                onClicked: win.main.markAll()
                Hint { text: "Mark all as read" }
            }
            IconButton {
                enabled: !win.main.looking
                icon: win.main.looking ? "hourglass_top" : "refresh"
                onClicked: win.main.look(true)
                Hint { text: "Look for new ones" }
            }
            IconButton {
                icon: "open_in_new"
                onClicked: {
                    win.main.open("");
                    Visibilities.close("mail");
                }
                Hint { text: "Open the mail program" }
            }
        }
        ListView {
            id: view
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, 480)
            visible: count > 0
            clip: true
            spacing: 2
            model: Rows {
                of: win.main.mails
            }

            delegate: Item {
                id: row
                required property int index
                readonly property var mail: win.main.mails[index] ?? ({ from: "", subject: "", user: "", at: 0 })

                width: view.width
                implicitHeight: 52

                StateLayer {
                    radius: Appearance.rounding.small
                    onClicked: {
                        win.main.open(row.mail.user);
                        Visibilities.close("mail");
                    }
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Appearance.padding.normal
                    anchors.rightMargin: Appearance.padding.small
                    spacing: Appearance.padding.normal

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        RowLayout {
                            Layout.fillWidth: true
                            StyledText {
                                Layout.fillWidth: true
                                text: row.mail.from
                                elide: Text.ElideRight
                                font.weight: 600
                            }
                            StyledText {
                                text: [win.main.accounts.length > 1 ? row.mail.user : "", row.mail.at ? When.ago(row.mail.at) : ""].filter(t => t).join("  ·  ")
                                font.pixelSize: Appearance.font.small
                                color: Theme.outline
                            }
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: row.mail.subject || "Without a subject"
                            elide: Text.ElideRight
                            color: Theme.overSurfaceVariant
                        }
                    }
                    IconButton {
                        icon: "mark_email_read"
                        onClicked: win.main.markRead(row.mail)
                        Hint { text: "Mark as read" }
                    }
                }
            }
        }
        StyledText {
            Layout.fillWidth: true
            visible: text !== ""
            wrapMode: Text.Wrap
            text: win.main.problems.map(p => `${p.user}: ${p.text}`).join("\n")
            color: Theme.error
            font.pixelSize: Appearance.font.small
        }
        TextButton {
            visible: !win.main.accounts.length || win.main.problems.length > 0
            icon: "settings"
            text: win.main.accounts.length ? "Look into the settings" : "Add a mailbox"
            onClicked: Plugins.settings("mail")
        }
    }
}

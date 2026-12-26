import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** What an update would bring, and the Arch news that you should read before. */
Panel {
    id: win

    name: "updates"
    nextToBar: true
    implicitWidth: 460

    Component.onCompleted: {
        if (!Updates.checkedAt)
            Updates.check();
    }

    ColumnLayout {
        width: parent.width
        spacing: Appearance.padding.normal

        RowLayout {
            Layout.fillWidth: true

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                StyledText {
                    Layout.fillWidth: true
                    text: Updates.checking ? "Looking for updates…" : Updates.count === 0 ? "Everything is up to date" : Updates.count === 1 ? "1 update" : `${Updates.count} updates`
                    font.pixelSize: Appearance.font.large
                    font.weight: 600
                }
                StyledText {
                    visible: Updates.checkedAt > 0
                    text: `Checked at ${Qt.formatTime(new Date(Updates.checkedAt), Config.bar.clock24h ? "hh:mm" : "h:mm ap")}`
                    font.pixelSize: Appearance.font.small
                    color: Theme.overSurfaceVariant
                }
            }
            IconButton {
                icon: "refresh"
                enabled: !Updates.checking
                opacity: enabled ? 1 : 0.4
                onClicked: Updates.check()
            }
        }

        StyledRect {
            Layout.fillWidth: true
            visible: Updates.restartNeeded
            implicitHeight: restart.implicitHeight + Appearance.padding.large * 2
            color: Theme.raised(Theme.surfaceContainerHigh)

            RowLayout {
                id: restart
                anchors.fill: parent
                anchors.margins: Appearance.padding.large
                spacing: Appearance.padding.normal

                MaterialIcon {
                    text: "restart_alt"
                    color: Theme.error
                }
                StyledText {
                    Layout.fillWidth: true
                    text: "There is a new kernel. Restart soon, or USB sticks and the like may not work."
                    wrapMode: Text.Wrap
                    font.pixelSize: Appearance.font.small
                }
            }
        }

        Repeater {
            model: Updates.news

            StyledRect {
                id: item
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: news.implicitHeight + Appearance.padding.large * 2
                color: Theme.alpha(Theme.error, 0.12)

                RowLayout {
                    id: news
                    anchors.fill: parent
                    anchors.margins: Appearance.padding.large
                    spacing: Appearance.padding.normal

                    MaterialIcon {
                        text: "newspaper"
                        color: Theme.error
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        StyledText {
                            Layout.fillWidth: true
                            text: item.modelData.title
                            wrapMode: Text.Wrap
                            font.weight: 600
                        }
                        StyledText {
                            text: `Arch news from ${item.modelData.date}. Click to read it`
                            font.pixelSize: Appearance.font.small
                            color: Theme.overSurfaceVariant
                        }
                    }
                }
                StateLayer {
                    onClicked: Apps.openWith(item.modelData.link)
                }
            }
        }

        ListView {
            id: packages
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(380, contentHeight)
            visible: Updates.count > 0
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}
            model: Updates.list

            delegate: RowLayout {
                id: pkg
                required property var modelData
                width: packages.width - Appearance.padding.normal
                height: 28
                spacing: Appearance.padding.normal

                StyledText {
                    Layout.fillWidth: true
                    text: pkg.modelData.name
                }
                StyledText {
                    visible: text !== ""
                    text: ({ aur: "AUR", flatpak: "Flatpak", firmware: "Firmware" })[pkg.modelData.source] ?? ""
                    font.pixelSize: Appearance.font.small
                    color: Theme.tertiary
                }
                StyledText {
                    Layout.maximumWidth: 210
                    text: pkg.modelData.from ? `${pkg.modelData.from}  →  ${pkg.modelData.to}` : pkg.modelData.to
                    font.pixelSize: Appearance.font.small
                    color: Theme.overSurfaceVariant
                }
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignRight

            TextButton {
                kind: "plain"
                icon: "undo"
                text: "Go back"
                onClicked: {
                    Visibilities.close("updates");
                    Updates.undo();
                }
                Hint {
                    text: "If the last update broke something. Asks before it does anything"
                }
            }
            TextButton {
                visible: Updates.count > 0
                kind: "filled"
                icon: "deployed_code_update"
                text: "Update everything"
                onClicked: {
                    Visibilities.close("updates");
                    Updates.install();
                }
            }
        }
    }
}

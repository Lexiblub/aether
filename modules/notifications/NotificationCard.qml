import Quickshell.Services.Notifications
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

StyledRect {
    id: root

    property var notif
    property bool isPopup: false
    readonly property bool critical: notif?.urgency === NotificationUrgency.Critical

    implicitHeight: layout.implicitHeight + Appearance.padding.large * 2
    radius: Appearance.rounding.large
    color: Theme.panel(Theme.surfaceContainerHigh)
    border.width: critical ? 1 : 0
    border.color: Theme.error

    Timer {
        running: root.isPopup && !root.critical
        interval: root.notif?.expireTimeout > 0 ? root.notif.expireTimeout : Config.notifs.popupTimeout
        onTriggered: Notifs.removePopup(root.notif)
    }

    ColumnLayout {
        id: layout
        anchors.fill: parent
        anchors.margins: Appearance.padding.large
        spacing: Appearance.padding.small

        RowLayout {
            spacing: Appearance.padding.normal

            IconImage {
                visible: source.toString().length > 0
                implicitSize: 36
                source: root.notif?.image || root.notif?.appIcon || ""
                asynchronous: true
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: root.notif?.appName ?? ""
                    font.pixelSize: Appearance.font.small
                    color: Theme.primary
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.notif?.summary ?? ""
                    font.weight: 600
                }
            }

            IconButton {
                icon: "close"
                iconSize: Appearance.font.normal
                onClicked: root.notif?.dismiss()
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: text.length > 0
            text: root.notif?.body ?? ""
            textFormat: Text.StyledText
            wrapMode: Text.Wrap
            maximumLineCount: 4
            color: Theme.onSurfaceVariant
        }

        RowLayout {
            visible: (root.notif?.actions?.length ?? 0) > 0
            spacing: Appearance.padding.small

            Repeater {
                model: root.notif?.actions ?? []

                StyledRect {
                    required property var modelData

                    implicitWidth: actionText.implicitWidth + Appearance.padding.large * 2
                    implicitHeight: 30
                    radius: Appearance.rounding.full
                    color: Theme.secondaryContainer

                    StyledText {
                        id: actionText
                        anchors.centerIn: parent
                        text: parent.modelData.text
                        font.pixelSize: Appearance.font.small
                        color: Theme.onSecondaryContainer
                    }

                    StateLayer {
                        onClicked: {
                            parent.modelData.invoke();
                            root.notif?.dismiss();
                        }
                    }
                }
            }
        }
    }
}

import Quickshell
import Quickshell.Services.Notifications
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.notifications
import qs.services
import qs.widgets

/** The notifications of one app. The newest is open, the others wait behind a click. */
StyledRect {
    id: root

    required property var group         // { app, list }
    property bool open: false
    property bool choosing: false       // the rules for this app
    readonly property var rule: Notifs.ruleFor(group.list[0])

    implicitHeight: col.implicitHeight + Appearance.padding.normal * 2
    radius: Appearance.rounding.large
    color: Theme.raised(Theme.surfaceContainerLow)

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: Appearance.padding.normal
        spacing: Appearance.padding.small

        RowLayout {
            Layout.fillWidth: true
            spacing: Appearance.padding.small

            AppIcon {
                name: Notifs.iconOf(root.group.list[0]).replace("image://icon/", "")
                symbol: "notifications"
                size: Appearance.font.large
            }
            StyledText {
                Layout.fillWidth: true
                text: root.group.app
                font.pixelSize: Appearance.font.small
                color: Theme.primary
            }
            TextButton {
                visible: root.group.list.length > 1
                implicitHeight: 26
                kind: "plain"
                icon: root.open ? "expand_less" : "expand_more"
                text: root.open ? "" : `${root.group.list.length - 1} more`
                onClicked: root.open = !root.open
            }
            IconButton {
                implicitHeight: 26
                icon: root.rule.show || root.rule.sound === false ? "notifications_paused" : "more_horiz"
                iconSize: Appearance.font.large
                active: root.choosing
                onClicked: root.choosing = !root.choosing
            }
            IconButton {
                implicitHeight: 26
                icon: "close"
                iconSize: Appearance.font.normal
                onClicked: Notifs.clear(root.group.list)
            }
        }

        Flow {
            Layout.fillWidth: true
            visible: root.choosing
            spacing: Appearance.padding.small

            Repeater {
                model: [
                    { text: "Normal", icon: "notifications", on: !root.rule.show, change: { show: undefined } },
                    { text: "Only here", icon: "notifications_paused", on: root.rule.show === "quiet", change: { show: "quiet" } },
                    { text: "Never", icon: "notifications_off", on: root.rule.show === "never", change: { show: "never" } },
                    { text: root.rule.sound === false ? "Silent" : "With sound", icon: root.rule.sound === false ? "volume_off" : "volume_up", on: false, hidden: !Config.notifs.sound, change: { sound: root.rule.sound === false } }
                ].filter(b => !b.hidden)

                TextButton {
                    required property var modelData
                    implicitHeight: 30
                    kind: modelData.on ? "filled" : "tonal"
                    icon: modelData.icon
                    text: modelData.text
                    onClicked: Notifs.setRule(root.group.app, modelData.change)
                }
            }
        }

        Repeater {
            model: ScriptModel {
                values: root.open ? root.group.list : root.group.list.slice(0, 1)
            }

            NotifRow {
                required property var modelData
                Layout.fillWidth: true
                notif: modelData
            }
        }
    }
}

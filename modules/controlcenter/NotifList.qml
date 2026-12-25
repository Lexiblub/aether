import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** The notifications that wait, and on request the ones that are gone. */
ColumnLayout {
    id: root

    property bool earlier: false

    spacing: Appearance.padding.normal

    function ago(at: real): string {
        const min = Math.round((Date.now() - at) / 60000);
        return min < 1 ? "now" : min < 60 ? `${min} min` : min < 1440 ? `${Math.floor(min / 60)} h` : Qt.formatDate(new Date(at), "ddd d MMM");
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 0

        StyledText {
            Layout.fillWidth: true
            text: root.earlier ? "Earlier" : Notifs.count ? `Notifications (${Notifs.count})` : "Notifications"
            font.weight: 600
        }
        IconButton {
            visible: Notifs.past.length > 0 || root.earlier
            icon: "history"
            iconSize: Appearance.font.large
            active: root.earlier
            onClicked: root.earlier = !root.earlier
            Hint {
                text: "The ones that are gone"
            }
        }
        IconButton {
            visible: Notifs.count > 0 || Notifs.past.length > 0
            icon: "clear_all"
            iconSize: Appearance.font.large
            onClicked: Notifs.clearAll()
        }
    }

    Repeater {
        model: ScriptModel {
            values: root.earlier ? [] : Notifs.groups
            objectProp: "key"
        }

        NotifGroup {
            required property var modelData
            Layout.fillWidth: true
            group: modelData
        }
    }

    Repeater {
        model: root.earlier ? Notifs.past : []

        StyledRect {
            id: old

            required property var modelData

            Layout.fillWidth: true
            implicitHeight: text.implicitHeight + Appearance.padding.normal * 2
            color: Theme.surfaceContainerLow

            ColumnLayout {
                id: text
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Appearance.padding.normal
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: `${old.modelData.app}  ·  ${root.ago(old.modelData.at)}`
                    font.pixelSize: Appearance.font.small
                    color: Theme.primary
                }
                StyledText {
                    Layout.fillWidth: true
                    text: old.modelData.summary
                    font.weight: 600
                    font.pixelSize: Appearance.font.small
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: old.modelData.body
                    textFormat: Text.StyledText
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    font.pixelSize: Appearance.font.small
                    color: Theme.overSurfaceVariant
                }
            }

            StateLayer {
                onClicked: Apps.copy(`${old.modelData.summary}\n${old.modelData.body.replace(/<br>/g, "\n").replace(/<[^>]*>/g, "")}`)
            }
        }
    }

    StyledText {
        visible: !root.earlier && Notifs.count === 0
        Layout.alignment: Qt.AlignHCenter
        text: "All caught up"
        color: Theme.overSurfaceVariant
    }
}

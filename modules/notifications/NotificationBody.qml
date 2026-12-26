import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

/** What is in a notification: text, picture, buttons, a field for the answer. */
ColumnLayout {
    id: root

    property var notif
    property bool showApp: true
    property int lines: 4
    property alias replying: reply.activeFocus

    signal done()                   // answered with one of the buttons

    readonly property string code: Notifs.code(notif)
    readonly property real progress: Notifs.progress(notif)
    readonly property var buttons: (notif?.actions ?? []).filter(a => a.identifier !== "default" && a.identifier !== "inline-reply" && a.text)

    spacing: Appearance.padding.small

    RowLayout {
        spacing: Appearance.padding.normal

        ClippingRectangle {
            visible: picture.source.toString() !== ""
            implicitWidth: 36
            implicitHeight: 36
            radius: root.notif?.image ? Appearance.rounding.small : 0
            color: "transparent"

            IconImage {
                id: picture
                anchors.fill: parent
                source: Icons.app(root.notif?.image) || (root.showApp ? Notifs.iconOf(root.notif) : "")
                asynchronous: true
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            StyledText {
                Layout.fillWidth: true
                visible: root.showApp && text !== ""
                text: root.notif?.appName ?? ""
                font.pixelSize: Appearance.font.small
                color: Theme.primary
            }
            StyledText {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.notif?.summary ?? ""
                font.weight: 600
                wrapMode: Text.Wrap
                maximumLineCount: 2
            }
        }
    }

    StyledText {
        Layout.fillWidth: true
        visible: text.length > 0
        text: Notifs.body(root.notif)
        textFormat: Text.StyledText
        wrapMode: Text.Wrap
        maximumLineCount: root.lines
        color: Theme.overSurfaceVariant
        onLinkActivated: link => {
            if (/^https?:/i.test(link))
                Apps.openWith(link);
        }

        HoverHandler {
            enabled: parent.hoveredLink !== ""
            cursorShape: Qt.PointingHandCursor
        }
    }

    Rectangle {
        Layout.fillWidth: true
        visible: root.progress >= 0
        implicitHeight: 6
        radius: 3
        color: Theme.raised(Theme.surfaceContainerHighest)

        Rectangle {
            width: parent.width * Math.max(0, root.progress)
            height: parent.height
            radius: 3
            color: Theme.primary
        }
    }

    Flow {
        Layout.fillWidth: true
        visible: root.code !== "" || root.buttons.length > 0
        spacing: Appearance.padding.small

        TextButton {
            visible: root.code !== ""
            implicitHeight: 30
            kind: "filled"
            icon: "content_copy"
            text: `Copy ${root.code}`
            onClicked: {
                Apps.copy(root.code);
                root.done();
            }
        }

        Repeater {
            model: root.buttons

            TextButton {
                required property var modelData
                implicitHeight: 30
                text: modelData.text
                onClicked: {
                    // The notification goes away with it, and this button too
                    const body = root;
                    modelData.invoke();
                    if (body?.done)
                        body.done();
                }
            }
        }
    }

    RowLayout {
        visible: root.notif?.hasInlineReply ?? false
        spacing: Appearance.padding.small

        function send(): void {
            if (reply.text.trim() === "")
                return;
            root.notif.sendInlineReply(reply.text);
            reply.clear();
            root.done();
        }

        StyledTextField {
            id: reply
            Layout.fillWidth: true
            font.pixelSize: Appearance.font.small
            topPadding: 6
            bottomPadding: 6
            placeholderText: root.notif?.inlineReplyPlaceholder || "Reply…"
            onAccepted: parent.send()
        }
        IconButton {
            icon: "send"
            iconSize: Appearance.font.large
            enabled: reply.text.trim() !== ""
            onClicked: parent.send()
        }
    }
}

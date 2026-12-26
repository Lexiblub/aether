import Quickshell.Services.Notifications
import QtQuick
import qs.config
import qs.services
import qs.widgets

/** A notification that pops up. Drag it to the side to be rid of it. */
StyledRect {
    id: root

    property var notif
    readonly property bool critical: notif?.urgency === NotificationUrgency.Critical
    readonly property bool busy: hover.hovered || body.replying || drag.active

    implicitHeight: body.implicitHeight + Appearance.padding.large * 2
    radius: Appearance.rounding.large
    color: Theme.panel(Theme.surfaceContainerHigh)
    border.width: critical ? 1 : 0
    border.color: Theme.error
    opacity: 1 - Math.min(0.8, Math.abs(drag.offset) / width)
    transform: Translate {
        x: drag.offset
    }

    Timer {
        // The time that the app asked for, but not forever: 0 means "until you close it"
        running: !root.critical && root.notif?.expireTimeout !== 0 && !root.busy
        interval: root.notif?.expireTimeout > 0 ? Math.max(1500, root.notif.expireTimeout) : Config.notifs.popupTimeout
        onTriggered: Notifs.removePopup(root.notif)
    }

    HoverHandler {
        id: hover
    }

    DragHandler {
        id: drag
        property real offset: active ? activeTranslation.x : 0
        target: null
        yAxis.enabled: false
        onActiveChanged: {
            if (!active && Math.abs(offset) > root.width * 0.3)
                root.notif?.dismiss();
        }
        Behavior on offset {
            enabled: !drag.active
            Anim { duration: Appearance.anim.fast }
        }
    }

    StateLayer {
        buttons: Qt.LeftButton | Qt.MiddleButton
        onClicked: Config.notifs.actionOnClick ? Notifs.open(root.notif) : Notifs.removePopup(root.notif)
        onMiddleClicked: root.notif?.dismiss()
    }

    NotificationBody {
        id: body
        anchors.fill: parent
        anchors.margins: Appearance.padding.large
        notif: root.notif
        onDone: Notifs.removePopup(root.notif)
    }

    IconButton {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: Appearance.padding.small
        visible: hover.hovered
        implicitHeight: 28
        color: Theme.surfaceContainerHighest
        icon: "close"
        iconSize: Appearance.font.normal
        onClicked: root.notif?.dismiss()
    }
}

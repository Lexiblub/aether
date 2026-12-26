import QtQuick
import qs.config
import qs.services

BarButton {
    icon: Notifs.dnd ? "notifications_off" : Notifs.count > 0 ? "notifications_unread" : "notifications"
    color: Notifs.count > 0 && !Notifs.dnd ? Theme.primary : Theme.overSurfaceVariant
    text: Notifs.count > 0 ? `${Notifs.count}` : ""
    hint: Notifs.dnd ? "Do not disturb" : `${Notifs.count} notifications`
    onClicked: openPanel("controlcenter", "notifications")
    onRightClicked: Notifs.toggleDnd()
    onMiddleClicked: Notifs.clearAll()
}

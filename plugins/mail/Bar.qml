import qs.modules.bar
import qs.services

/** How many mails are unread. Not there if there are none. */
BarButton {
    readonly property var main: Plugins.mains.mail
    readonly property int unread: main?.unread ?? 0

    shown: unread > 0
    icon: "mail"
    text: unread > 99 ? "99+" : `${unread}`
    hint: main?.mails[0] ? `${main.mails[0].from}: ${main.mails[0].subject}` : "Mail"
    onClicked: Visibilities.toggle("mail", "")
    onRightClicked: main.open("")
}

import qs.modules.bar
import qs.services

/** How many headlines are new. Not there if there are none. */
BarButton {
    readonly property int unread: Plugins.mains.feeds?.unread.length ?? 0

    shown: unread > 0
    icon: "newspaper"
    text: unread > 99 ? "99+" : `${unread}`
    hint: "News"
    onClicked: Visibilities.toggle("feeds", "")
    onRightClicked: Plugins.mains.feeds.mark(Plugins.mains.feeds.items.map(i => i.link), true)
}

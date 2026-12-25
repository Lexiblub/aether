import qs.modules.bar
import qs.services

/** How many notifications are unread. Not there if there are none. */
BarButton {
    readonly property var main: Plugins.mains.github
    readonly property int count: main?.list.length ?? 0

    shown: count > 0
    icon: "code"
    text: count > 49 ? "49+" : `${count}`
    hint: main?.list[0]?.title ?? ""
    onClicked: Visibilities.toggle("github", "")
}

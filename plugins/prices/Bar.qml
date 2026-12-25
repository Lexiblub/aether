import QtQuick
import qs.config
import qs.modules.bar
import qs.services

/** The first one that you follow. */
BarButton {
    id: root
    readonly property var main: Plugins.mains.prices ?? null
    readonly property var first: main?.list[0] ?? null
    readonly property bool up: first && main.change(first) >= 0

    shown: first !== null && !isNaN(first.price)
    icon: up ? "trending_up" : "trending_down"
    color: up ? Theme.overSurfaceVariant : Theme.error
    text: first ? main.percent(first).replace(/^[+−]/, "") : ""
    hint: first ? `${first.name}: ${main.money(first)}` : ""
    onClicked: Visibilities.toggleFrom(root, "prices", "")

    Looks {
        main: root.main
    }
}

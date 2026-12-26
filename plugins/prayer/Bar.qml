import qs.modules.bar
import qs.services

/** The next one. */
BarButton {
    readonly property var main: Plugins.mains.prayer

    shown: !!main?.next
    icon: "mosque"
    text: main?.next ? main.clock(main.next.at) : ""
    hint: main?.next ? main.next.name : ""
    filled: main?.calling ?? false
    onClicked: main.calling ? main.quiet() : Visibilities.toggle("prayer", "")
}

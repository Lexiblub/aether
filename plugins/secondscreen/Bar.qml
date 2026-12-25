import qs.config
import qs.modules.bar
import qs.services

/** While another device sees a screen of this laptop. A click shows how to connect, the right button stops it. */
BarButton {
    readonly property var main: Plugins.mains.secondscreen

    shown: main?.on ?? false
    icon: "screen_share"
    color: Theme.tertiary
    hint: main?.extra ? "A tablet is the second screen" : "This screen is also somewhere else"
    onClicked: Visibilities.toggle("secondscreen", "")
    onRightClicked: main.stop()
}

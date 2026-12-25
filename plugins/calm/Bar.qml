import qs.modules.bar
import qs.services

/** While it plays. The wheel changes the volume, the right button stops it. */
BarButton {
    readonly property var main: Plugins.mains.calm

    shown: main?.playing ?? false
    icon: "spa"
    hint: main?.names.join(", ") ?? ""
    onClicked: Visibilities.toggle("calm", "")
    onRightClicked: main.stop()
    onScrolled: by => {
        main.setVolume(main.volume + by * 0.05);
        Indicator.say("spa", `${Math.round(main.volume * 100)} %`);
    }
}

import qs.services
import qs.modules.bar

/** While it plays. A click stops it, the wheel changes the volume. */
BarButton {
    readonly property var main: Plugins.mains.radio

    shown: main?.playing ?? false
    icon: "radio"
    hint: main?.title || main?.station?.name || ""
    onClicked: main.stop()
    onRightClicked: main.step(1)
    onMiddleClicked: main.step(1)
    onScrolled: by => {
        const volume = Math.max(0, Math.min(100, Plugins.option("radio", "volume", 80) + by * 5));
        main.volume(volume);
        Indicator.say("radio", `Radio ${volume}%`);
    }
}

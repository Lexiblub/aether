import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.settings
import qs.services

ColumnLayout {
    spacing: Appearance.padding.normal

    OptionChoice {
        label: "What"
        options: ["season", "weather", "snow", "rain", "leaves", "petals", "fireflies"]
        names: ({ season: "With the season", weather: "Like outside", snow: "Snow", rain: "Rain", leaves: "Leaves", petals: "Petals", fireflies: "Fireflies" })
        current: Plugins.option("seasons", "kind", "season")
        onSelected: v => Plugins.setOption("seasons", "kind", v)
    }
    Note {
        visible: Plugins.option("seasons", "kind", "season") === "weather" && !Config.weather.enabled
        text: "For that, switch the weather on: Settings, Weather."
    }
    OptionSlider {
        label: "How much"
        value: Plugins.option("seasons", "count", 60)
        from: 10; to: 150; stepSize: 10
        fmt: v => `${Math.round(v)}`
        onMoved: v => Plugins.setOption("seasons", "count", Math.round(v))
    }
    OptionToggle {
        label: "In front of the windows"
        desc: "Then it never rests, except behind a window that fills the screen"
        checked: Plugins.option("seasons", "front", false)
        onToggled: v => Plugins.setOption("seasons", "front", v)
    }
    OptionToggle {
        label: "Also on battery"
        checked: Plugins.option("seasons", "battery", false)
        onToggled: v => Plugins.setOption("seasons", "battery", v)
    }
}

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.settings
import qs.services

ColumnLayout {
    spacing: Appearance.padding.normal

    OptionSlider {
        label: "When nobody is there for"
        value: Plugins.option("saver", "after", 3)
        from: 1; to: 30; stepSize: 1
        fmt: v => `${Math.round(v)} min`
        onMoved: v => Plugins.setOption("saver", "after", Math.round(v))
    }
    Note {
        visible: Config.power.lockAfter > 0 && Config.power.lockAfter <= Plugins.option("saver", "after", 3)
        text: `The screen locks after ${Config.power.lockAfter} minutes, so you would never see it. The page Power has that setting.`
    }
    OptionChoice {
        label: "Show"
        options: ["clock", "pictures"]
        names: ({ clock: "The time", pictures: "Your wallpapers" })
        current: Plugins.option("saver", "show", "clock")
        onSelected: v => Plugins.setOption("saver", "show", v)
    }
    OptionToggle {
        visible: Battery.present
        label: "On battery, too"
        checked: Plugins.option("saver", "onBattery", false)
        onToggled: v => Plugins.setOption("saver", "onBattery", v)
    }
}

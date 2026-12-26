import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.settings
import qs.services

ColumnLayout {
    spacing: Appearance.padding.normal

    OptionSlider {
        label: "Pictures a second"
        desc: "More looks smoother, and needs more power"
        value: Plugins.option("engine", "fps", 24)
        from: 10; to: 60; stepSize: 2
        fmt: v => `${Math.round(v)}`
        onMoved: v => Plugins.setOption("engine", "fps", Math.round(v))
    }
    OptionToggle {
        label: "With sound"
        checked: Plugins.option("engine", "sound", false)
        onToggled: v => Plugins.setOption("engine", "sound", v)
    }
    OptionToggle {
        label: "Also on battery"
        checked: Plugins.option("engine", "battery", false)
        onToggled: v => Plugins.setOption("engine", "battery", v)
    }
}

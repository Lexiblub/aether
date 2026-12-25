import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.settings
import qs.services

ColumnLayout {
    spacing: Appearance.padding.normal

    OptionChoice {
        label: "Shape"
        options: ["cross", "dot", "circle"]
        names: ({ cross: "Cross", dot: "Dot", circle: "Circle" })
        current: Plugins.option("crosshair", "shape", "cross")
        onSelected: v => Plugins.setOption("crosshair", "shape", v)
    }
    OptionSlider {
        label: "Size"
        value: Plugins.option("crosshair", "size", 18)
        from: 6; to: 60; stepSize: 2
        fmt: v => `${Math.round(v)}px`
        onMoved: v => Plugins.setOption("crosshair", "size", Math.round(v))
    }
    OptionText {
        label: "Color"
        placeholder: "#39ff6a"
        value: Plugins.option("crosshair", "color", "")
        onEdited: v => Plugins.setOption("crosshair", "color", /^#[0-9a-fA-F]{6}$/.test(v) ? v : "")
    }
}

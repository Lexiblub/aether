import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.settings
import qs.services

ColumnLayout {
    id: page
    readonly property string size: Plugins.option("secondscreen", "size", "1280x800")
    readonly property var usual: ["1280x800", "1920x1080", "1920x1200", "2560x1600", "2360x1640"]

    function set(key: string, value: var): void {
        Plugins.setOption("secondscreen", key, value);
    }

    spacing: Appearance.padding.normal

    OptionSelect {
        label: "Size"
        desc: "How many pixels the second screen has. Fewer are faster"
        entries: [...usual, ...(usual.includes(page.size) ? [] : [page.size])].map(s => ({ name: s.replace("x", " × "), value: s }))
        current: page.size
        onSelected: v => page.set("size", v)
    }
    OptionSlider {
        label: "Scale"
        value: Plugins.option("secondscreen", "scale", 1)
        from: 1; to: 3; stepSize: 0.25
        fmt: v => `${Math.round(v * 100)} %`
        onMoved: v => page.set("scale", v)
    }
    OptionChoice {
        label: "Where it is"
        options: ["auto-left", "auto-right", "auto-up", "auto-down"]
        names: ({ "auto-left": "Left", "auto-right": "Right", "auto-up": "Above", "auto-down": "Below" })
        current: Plugins.option("secondscreen", "side", "auto-right")
        onSelected: v => page.set("side", v)
    }
    OptionToggle {
        label: "The other device can click and type"
        checked: Plugins.option("secondscreen", "touch", true)
        onToggled: v => page.set("touch", v)
    }
}

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.settings
import qs.services

ColumnLayout {
    id: page
    readonly property var main: Plugins.mains.feeds

    spacing: Appearance.padding.normal

    OptionList {
        label: "Pages"
        items: Plugins.option("feeds", "list", [])
        fields: [{ key: "url", placeholder: "lwn.net, or the address of a feed", part: 0.7 }, { key: "name", placeholder: "Name, if you like", part: 0.3 }]
        onEdited: list => Plugins.setOption("feeds", "list", list)
    }
    Note {
        visible: (page.main?.problems.length ?? 0) > 0
        text: page.main?.problems.map(f => `${page.main.nameOf(f)}: ${f.problem}`).join("\n") ?? ""
    }
    OptionChoice {
        label: "Look for new ones"
        options: ["15", "60", "240", "0"]
        names: ({ 15: "Every 15 minutes", 60: "Every hour", 240: "Every 4 hours", 0: "When I ask" })
        current: `${Plugins.option("feeds", "every", 60)}`
        onSelected: v => Plugins.setOption("feeds", "every", parseInt(v))
    }
    OptionToggle {
        label: "Tell me about new ones"
        desc: "With one notification, however many there are"
        checked: Plugins.option("feeds", "tell", false)
        onToggled: v => Plugins.setOption("feeds", "tell", v)
    }
}

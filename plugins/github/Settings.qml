import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.settings
import qs.services

ColumnLayout {
    id: page
    readonly property var main: Plugins.mains.github
    readonly property string server: main?.server ?? "github.com"

    spacing: Appearance.padding.normal

    OptionText {
        label: "Server"
        value: Plugins.option("github", "server", "")
        placeholder: "github.com. Or codeberg.org, or another one with Forgejo or Gitea"
        onEdited: v => Plugins.setOption("github", "server", v.trim())
    }
    OptionSecret {
        label: "Key"
        name: `github:${page.server}`
        placeholder: page.server === "github.com" ? "Not needed if the program gh is logged in" : "An access token that may read and write notifications"
        onChanged: page.main.again()
    }
    Note {
        text: page.main?.problem ? page.main.problem : page.main?.asked ? `It works. ${page.main.list.length} unread` : "One moment…"
    }
    Note {
        visible: page.server === "github.com"
        text: "Make one at github.com/settings/tokens, a classic one, with nothing but \"notifications\" ticked. It can't see or change your code."
    }
    OptionChoice {
        label: "Look for new ones"
        options: ["2", "5", "15", "0"]
        names: ({ 2: "Every 2 minutes", 5: "Every 5", 15: "Every 15", 0: "When I ask" })
        current: `${Plugins.option("github", "every", 5)}`
        onSelected: v => Plugins.setOption("github", "every", parseInt(v))
    }
    OptionToggle {
        label: "Tell me about new ones"
        checked: Plugins.option("github", "tell", true)
        onToggled: v => Plugins.setOption("github", "tell", v)
    }
}

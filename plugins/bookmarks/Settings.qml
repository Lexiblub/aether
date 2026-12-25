import qs.modules.settings
import qs.services

OptionToggle {
    label: "Also pages you visit often"
    desc: "From the history of Firefox. Nothing leaves this laptop"
    checked: Plugins.option("bookmarks", "often", false)
    onToggled: v => Plugins.setOption("bookmarks", "often", v)
}

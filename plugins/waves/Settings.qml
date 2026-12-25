import qs.modules.settings
import qs.services

OptionToggle {
    label: "Also on battery"
    desc: "Listening to the sound all the time costs a little"
    checked: Plugins.option("waves", "onBattery", false)
    onToggled: v => Plugins.setOption("waves", "onBattery", v)
}

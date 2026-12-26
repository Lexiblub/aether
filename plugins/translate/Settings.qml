import qs.modules.settings
import qs.services

OptionText {
    label: "Translate into"
    placeholder: `The language of the system: ${Plugins.mains.translate?.own ?? ""}`
    value: Plugins.option("translate", "to", "")
    onEdited: v => Plugins.setOption("translate", "to", v.trim())
}

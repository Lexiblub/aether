import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.settings
import qs.services

ColumnLayout {
    spacing: Appearance.padding.normal

    OptionText {
        label: "Folders with your projects, with a comma between them"
        value: Plugins.option("projects", "folders", []).join(", ")
        placeholder: "~/Projects, ~/Code, ~/git and some more"
        onEdited: v => {
            const list = v.split(",").map(f => f.trim()).filter(f => f);
            Plugins.setOption("projects", "folders", list.length ? list : undefined);
        }
    }
    OptionText {
        label: "Open all of them with"
        value: Plugins.option("projects", "editor", "")
        placeholder: "The program that had it open last. Or a command, such as zeditor or kitty nvim"
        onEdited: v => Plugins.setOption("projects", "editor", v.trim())
    }
}

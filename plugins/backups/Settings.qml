import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.settings
import qs.services
import qs.widgets

ColumnLayout {
    id: page
    readonly property var main: Plugins.mains.backups
    readonly property string place: Plugins.option("backups", "place", "")

    spacing: Appearance.padding.normal

    OptionText {
        label: "Where to"
        value: page.place
        placeholder: "A folder on another disk. Or a server, such as sftp:me@server:/copies, rest:https://… or rclone:…"
        folder: true
        onEdited: v => Plugins.setOption("backups", "place", v.trim())
    }
    Flow {
        Layout.fillWidth: true
        visible: !page.place && Drives.list.some(d => d.mounted)
        spacing: Appearance.padding.small
        Repeater {
            model: Drives.list.filter(d => d.mounted)
            TextButton {
                required property var modelData
                icon: "hard_drive"
                text: `Use ${modelData.name}`
                onClicked: Plugins.setOption("backups", "place", `${modelData.mounted}/Backup of ${Quickshell.env("HOSTNAME") || "my laptop"}`)
            }
        }
    }
    OptionSecret {
        label: "Password. It encrypts the copies"
        name: "backups"
        placeholder: "A new one, or the one of the backup that is there already"
        suggest: true
    }
    Note {
        text: "Write the password down and keep it somewhere else. If this laptop is gone, nobody can open the backup without it, not even you."
    }
    OptionText {
        label: "What, with a comma between the folders. ~ is everything that is yours"
        value: Plugins.option("backups", "folders", ["~"]).join(", ")
        onEdited: v => {
            const list = v.split(",").map(f => f.trim()).filter(f => f);
            Plugins.setOption("backups", "folders", list.length ? list : ["~"]);
        }
    }
    OptionChoice {
        label: "How often"
        options: ["1", "24", "168", "0"]
        names: ({ 1: "Every hour", 24: "Every day", 168: "Every week", 0: "When I ask" })
        current: `${Plugins.option("backups", "every", 24)}`
        onSelected: v => Plugins.setOption("backups", "every", parseInt(v))
    }
    Note {
        visible: page.main !== undefined
        text: page.main?.running ? `At work: ${page.main.state}` : page.main?.problem ? page.main.problem
            : page.main?.last.at ? `Last time: ${page.main.state}. ${page.main.last.changed} new or changed files, ${Math.max(1, Math.round(page.main.last.bytes / 1e6))} MB.${page.main.last.unread ? " Some files belong to others and are not in it." : ""}`
            : "Caches, the trash and things that can be loaded again are left out. Of each day one copy stays for two weeks, then one of each week and each month."
    }
    Flow {
        Layout.fillWidth: true
        spacing: Appearance.padding.small
        visible: page.place !== "" && page.main !== undefined
        TextButton {
            icon: "settings_backup_restore"
            text: "Back up now"
            enabled: !page.main?.running
            onClicked: page.main.start(true)
        }
        TextButton {
            visible: (page.main?.last.at ?? 0) > 0
            icon: "history"
            text: page.main?.opened ? "Close the copies" : "Look into the copies"
            onClicked: page.main.opened ? page.main.close() : page.main.open()
        }
    }
}

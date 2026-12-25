import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.settings
import qs.services

ColumnLayout {
    spacing: Appearance.padding.normal

    OptionSelect {
        label: "Where files go"
        entries: [
            { name: "litterbox.catbox.moe, for an hour", value: "hour" },
            { name: "litterbox.catbox.moe, for a day", value: "day" },
            { name: "litterbox.catbox.moe, for three days", value: "days3" },
            { name: "catbox.moe, for good", value: "stay" },
            { name: "0x0.st, for a month or longer", value: "0x0" },
            { name: "A command of your own", value: "own" }
        ]
        current: Plugins.option("upload", "service", "day")
        onSelected: v => Plugins.setOption("upload", "service", v)
    }
    OptionText {
        visible: Plugins.option("upload", "service", "day") === "own"
        label: "Your command. It prints the link"
        value: Plugins.option("upload", "command", "")
        placeholder: "Such as: curl -F file=@{file} https://files.example.org"
        onEdited: v => Plugins.setOption("upload", "command", v)
    }
    Note {
        text: "Photos also tell where they were taken. If perl-image-exiftool is installed, Aether takes the place out before it uploads them."
    }
    OptionSelect {
        label: "Search with pictures"
        desc: "The part of the screen goes to litterbox.catbox.moe for an hour, and the search engine fetches it there"
        entries: [{ name: "Google Lens", value: "google" }, { name: "Bing", value: "bing" }, { name: "Yandex", value: "yandex" }, { name: "TinEye", value: "tineye" }]
        current: Plugins.option("upload", "engine", "google")
        onSelected: v => Plugins.setOption("upload", "engine", v)
    }
}

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.settings
import qs.services

ColumnLayout {
    spacing: Appearance.padding.normal

    OptionText {
        label: "Folder"
        value: Plugins.option("download", "folder", "")
        placeholder: "~/Downloads"
        folder: true
        onEdited: v => Plugins.setOption("download", "folder", v.trim())
    }
    OptionChoice {
        label: "Videos up to"
        options: ["720", "1080", "1440", "0"]
        names: ({ 720: "720p", 1080: "1080p", 1440: "1440p", 0: "The best" })
        current: `${Plugins.option("download", "height", 1080)}`
        onSelected: v => Plugins.setOption("download", "height", parseInt(v))
    }
    OptionChoice {
        label: "Sound as"
        options: ["mp3", "opus", "m4a", "flac"]
        current: Plugins.option("download", "sound", "mp3")
        onSelected: v => Plugins.setOption("download", "sound", v)
    }
    OptionToggle {
        label: "With subtitles"
        desc: "In your language and in English, if there are any"
        checked: Plugins.option("download", "words", false)
        onToggled: v => Plugins.setOption("download", "words", v)
    }
    OptionToggle {
        label: "Whole playlists"
        desc: "If the link belongs to one"
        checked: Plugins.option("download", "lists", false)
        onToggled: v => Plugins.setOption("download", "lists", v)
    }
    OptionSelect {
        label: "Log in like the browser"
        desc: "For pages that show a video only to members. It reads the cookies of that browser"
        entries: [{ name: "No", value: "" }, { name: "Firefox", value: "firefox" }, { name: "Chromium", value: "chromium" }, { name: "Chrome", value: "chrome" }, { name: "Brave", value: "brave" }, { name: "Vivaldi", value: "vivaldi" }, { name: "Edge", value: "edge" }]
        current: Plugins.option("download", "cookies", "")
        onSelected: v => Plugins.setOption("download", "cookies", v)
    }
}

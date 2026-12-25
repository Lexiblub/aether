import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.settings
import qs.services

ColumnLayout {
    spacing: Appearance.padding.normal

    OptionChoice {
        label: "How sharp"
        options: ["1024", "1600", "0"]
        names: ({ "1024": "Saves power", "1600": "Good", "0": "Like the phone" })
        current: `${Plugins.option("phonescreen", "size", 1600)}`
        onSelected: v => Plugins.setOption("phonescreen", "size", parseInt(v))
    }
    OptionToggle {
        label: "Its sound plays here"
        desc: "From Android 11 on"
        checked: Plugins.option("phonescreen", "sound", true)
        onToggled: v => Plugins.setOption("phonescreen", "sound", v)
    }
    OptionToggle {
        label: "The screen of the phone goes off"
        checked: Plugins.option("phonescreen", "dark", false)
        onToggled: v => Plugins.setOption("phonescreen", "dark", v)
    }
    OptionToggle {
        label: "Also without the cable"
        desc: "After you connected it once. Until the phone is switched off, it then listens to this laptop in every Wi-Fi"
        checked: Plugins.option("phonescreen", "wireless", false)
        onToggled: v => Plugins.setOption("phonescreen", "wireless", v)
    }
    OptionChoice {
        label: "As a webcam, use the camera"
        options: ["back", "front"]
        names: ({ back: "On the back", front: "On the front" })
        current: Plugins.option("phonescreen", "facing", "back")
        onSelected: v => Plugins.setOption("phonescreen", "facing", v)
    }
    Note {
        text: "The webcam also needs v4l2loopback-dkms and linux-headers, and Android 12."
    }
}

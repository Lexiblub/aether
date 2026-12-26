import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.settings
import qs.services

ColumnLayout {
    id: page
    readonly property var main: Plugins.mains.home

    spacing: Appearance.padding.normal

    OptionText {
        label: "Address of Home Assistant"
        value: Plugins.option("home", "address", "")
        placeholder: "homeassistant.local, or https://home.example.org"
        onEdited: v => Plugins.setOption("home", "address", v.trim())
    }
    OptionSecret {
        label: "Key"
        name: "home"
        placeholder: "A long-lived access token"
        onChanged: page.main.look()
    }
    Note {
        text: "Make one in Home Assistant: a click on your name, then Security, at the very bottom. With the one of an administrator, Aether also knows the rooms."
    }
    Note {
        visible: page.main !== undefined && page.main.address !== ""
        text: page.main?.problem ? page.main.problem : page.main?.things.length ? `It works. ${page.main.things.length} things. In the panel, the right button makes one a favorite` : "One moment…"
    }
}

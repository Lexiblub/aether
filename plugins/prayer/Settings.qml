import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.settings
import qs.services
import qs.widgets
import "times.js" as Times

ColumnLayout {
    id: page
    readonly property var main: Plugins.mains.prayer

    spacing: Appearance.padding.normal

    Note {
        text: page.main?.place ? `${Plugins.option("prayer", "place", "") ? "Your place" : `The place of the weather${Config.weather.locationName ? `, ${Config.weather.locationName}` : ""}`}: ${page.main.place.latitude}, ${page.main.place.longitude}` : "It takes the place of the weather, even if the weather is off. Or give another one below."
    }
    TextButton {
        icon: "location_on"
        text: "Search for a place"
        onClicked: Visibilities.open("settings", "weather")
    }
    OptionText {
        label: "Another place"
        value: Plugins.option("prayer", "place", "")
        placeholder: "Latitude and longitude, such as 52.52, 13.41"
        onEdited: v => Plugins.setOption("prayer", "place", v.trim())
    }
    OptionSelect {
        label: "Calculated like"
        entries: Object.keys(Times.methods).map(id => ({ name: Times.methods[id].name, value: id }))
        current: Plugins.option("prayer", "method", "mwl")
        onSelected: v => Plugins.setOption("prayer", "method", v)
    }
    OptionToggle {
        label: "Asr after the Hanafi school"
        desc: "Later, when the shadow is twice as long"
        checked: Plugins.option("prayer", "hanafi", false)
        onToggled: v => Plugins.setOption("prayer", "hanafi", v)
    }
    OptionToggle {
        label: "Tell me when it is time"
        checked: Plugins.option("prayer", "tell", true)
        onToggled: v => Plugins.setOption("prayer", "tell", v)
    }
    OptionSlider {
        label: "And before"
        value: Plugins.option("prayer", "before", 0)
        from: 0; to: 60; stepSize: 5
        fmt: v => v ? `${Math.round(v)} min` : "no"
        onMoved: v => Plugins.setOption("prayer", "before", Math.round(v))
    }
    OptionText {
        label: "Call to prayer"
        value: Plugins.option("prayer", "sound", "")
        placeholder: "A sound file of yours. Without one it is only a notification"
        files: ["Sounds (*.mp3 *.ogg *.opus *.flac *.wav *.m4a)"]
        onEdited: v => Plugins.setOption("prayer", "sound", v.trim())
    }
    TextButton {
        visible: Plugins.option("prayer", "sound", "") !== ""
        icon: page.main?.calling ? "stop" : "play_arrow"
        text: page.main?.calling ? "Stop" : "Listen to it"
        onClicked: page.main.calling ? page.main.quiet() : page.main.tryIt()
    }
    OptionSlider {
        label: "Islamic date"
        desc: "Where people look for the moon, it can differ from the calculated one"
        value: Plugins.option("prayer", "moon", 0)
        from: -2; to: 2; stepSize: 1
        fmt: v => v ? `${v > 0 ? "+" : ""}${Math.round(v)} ${Math.abs(v) === 1 ? "day" : "days"}` : "as calculated"
        onMoved: v => Plugins.setOption("prayer", "moon", Math.round(v))
    }
    Repeater {
        model: ["Fajr", "Dhuhr", "Asr", "Maghrib", "Isha"]
        OptionSlider {
            required property string modelData
            label: `${modelData}, minutes earlier or later`
            value: Plugins.option("prayer", "shift", ({}))[modelData] ?? 0
            from: -30; to: 30; stepSize: 1
            fmt: v => `${v > 0 ? "+" : ""}${Math.round(v)}`
            onMoved: v => Plugins.setOption("prayer", "shift", Object.assign({}, Plugins.option("prayer", "shift", ({})), { [modelData]: Math.round(v) }))
        }
    }
}

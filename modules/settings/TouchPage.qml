import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

ColumnLayout {
    spacing: Appearance.padding.large

    SettingsGroup {
        title: "KEYBOARD ON THE SCREEN"

        Note {
            text: "It has the keys of your own layout. Hold a letter for its accents. Touch Shift, Ctrl or Alt for one key, or twice to keep it down. Super + O shows and hides it."
        }
        OptionToggle {
            label: "Show it when you touch a text field"
            desc: "In tablet mode, for the text fields of Aether. For other apps, touch the keyboard in the bar or swipe up from the lower edge"
            checked: Config.screenKeyboard.auto
            onToggled: v => Config.screenKeyboard.auto = v
        }
        OptionToggle {
            label: "Windows make room for it"
            desc: "Otherwise it covers the lower part of them"
            checked: Config.screenKeyboard.push
            onToggled: v => Config.screenKeyboard.push = v
        }
        OptionSlider {
            label: "Size"
            value: Config.screenKeyboard.size
            from: 0.6; to: 1.6; stepSize: 0.05
            fmt: v => `${Math.round(v * 100)}%`
            onMoved: v => Config.screenKeyboard.size = v
        }
    }

    SettingsGroup {
        id: edges
        title: "SWIPE IN FROM AN EDGE"

        readonly property var what: Actions.choices()

        OptionChoice {
            label: "With a finger"
            options: ["tablet", "always", "never"]
            names: ({ tablet: "In tablet mode", always: "Always", never: "Never" })
            current: Config.touch.edges
            onSelected: v => Config.touch.edges = v
        }

        component Edge: OptionSelect {
            property string edge
            visible: Config.touch.edges !== "never"
            entries: edges.what
            current: Config.touch[edge]
            onSelected: v => Config.touch[edge] = v
        }
        Edge { label: "From the left"; edge: "fromLeft" }
        Edge { label: "From the right"; edge: "fromRight" }
        Edge { label: "From the top"; edge: "fromTop" }
        Edge { label: "From below"; edge: "fromBottom" }
    }

    SettingsGroup {
        title: "TABLET MODE"

        Note {
            text: `It starts by itself when you fold the laptop, if the laptop tells. ${Tablet.folded ? "Right now it is folded." : "You can also switch it on in the control center."}`
        }
        OptionToggle {
            label: "Tablet mode now"
            desc: "The lock screen gets a keyboard to touch, text fields open it, and swipes from the edges work"
            checked: Tablet.on
            onToggled: Tablet.toggle()
        }
        OptionToggle {
            enabled: ScreenRotation.available
            label: "Rotate the screen by itself"
            desc: ScreenRotation.available ? "When you turn or fold the laptop" : "This laptop has no sensor for it, or iio-sensor-proxy is not installed"
            checked: Config.rotation.auto
            onToggled: v => Config.rotation.auto = v
        }
    }
}

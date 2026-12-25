import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

ColumnLayout {
    spacing: Appearance.padding.large

    Component.onCompleted: Schemes.look()

    function themes(flavor: string): var {
        return Schemes.all.filter(t => (t.flavor === "light") === (flavor === "light")).map(t => ({ name: t.label, value: t.name }));
    }

    function themeName(theme: string): string {
        return Schemes.all.find(t => t.name === theme)?.label ?? theme;
    }

    SettingsGroup {
        title: "COLORS"

        OptionSelect {
            label: "Theme"
            desc: "Your own go into ~/.config/aether/themes"
            entries: [
                { name: "From the wallpaper", value: "dynamic" }, { name: "From one color", value: "color" },
                { name: "Dark", entries: themes("dark") }, { name: "Light", entries: themes("light") }
            ]
            current: Config.appearance.scheme
            shown: ({ dynamic: "From the wallpaper", color: "From one color" })[Config.appearance.scheme] ?? themeName(Config.appearance.scheme)
            onSelected: v => Schemes.set(v)
        }
        RowLayout {
            spacing: Appearance.padding.small
            TextButton {
                icon: "palette"
                text: "See all of them"
                onClicked: Visibilities.open("wallpaper", "themes")
            }
        }
        OptionToggle {
            label: "Dark colors"
            desc: Schemes.made || Theme.scheme.pair || Config.appearance.partner ? "Every theme has a partner for the day or for the night" : "This theme has no partner. Choose one below"
            checked: Theme.isDark
            onToggled: v => Schemes.setDark(v)
        }
        OptionText {
            visible: Config.appearance.scheme === "color"
            label: "The color"
            placeholder: "#8b7cf6"
            value: Config.appearance.color
            onEdited: v => {
                if (!/^#?[0-9a-fA-F]{6}$/.test(v))
                    return;
                Config.appearance.color = `#${v.replace("#", "")}`;
                Schemes.generate();
            }
        }
        OptionChoice {
            visible: Schemes.made
            label: "How the colors are made"
            options: Object.keys(Schemes.styles)
            names: Schemes.styles
            current: Config.appearance.style
            onSelected: v => {
                Config.appearance.style = v;
                Schemes.generate();
            }
        }
        OptionSlider {
            visible: Schemes.made
            label: "Contrast"
            value: Config.appearance.contrast
            from: -1; to: 1; stepSize: 0.1
            fmt: v => v === 0 ? "Normal" : v > 0 ? `+${Math.round(v * 100)}%` : `${Math.round(v * 100)}%`
            onMoved: v => {
                Config.appearance.contrast = v;
                Schemes.generate();
            }
        }
    }

    SettingsGroup {
        title: "DAY AND NIGHT"

        OptionChoice {
            label: "Light by day, dark at night"
            options: ["off", "sun", "times"]
            names: ({ off: "Never by itself", sun: "With the sun", times: "At set times" })
            current: Config.appearance.dayNight
            onSelected: v => Config.appearance.dayNight = v
        }
        OptionSelect {
            label: Theme.isDark ? "Theme for the day" : "Theme for the night"
            visible: !Schemes.made
            entries: themes(Theme.isDark ? "light" : "dark")
            current: Config.appearance.partner || (Theme.scheme.pair ?? "")
            shown: themeName(current) || "Choose one"
            onSelected: v => Config.appearance.partner = v
        }
        OptionChoice {
            label: "Night light"
            desc: "Warmer colors, so that you get tired in time"
            options: ["off", "sun", "times", "always"]
            names: ({ off: "Off", sun: "After sunset", times: "At set times", always: "Always" })
            current: Config.nightLight.when
            onSelected: v => Config.nightLight.when = v
        }
        OptionSlider {
            label: "How warm"
            value: Config.nightLight.temperature
            from: 2000; to: 6000; stepSize: 100
            fmt: v => `${Math.round(v)} K`
            onMoved: v => Config.nightLight.temperature = Math.round(v)
        }
        Note {
            visible: !NightLight.installed
            text: "Without the program hyprsunset, a shader does it. That costs a little more power."
        }
        RowLayout {
            Layout.fillWidth: true
            visible: Config.appearance.dayNight === "times" || Config.nightLight.when === "times"
            spacing: Appearance.padding.large

            OptionText {
                label: "The day begins at"
                placeholder: "07:00"
                value: Config.appearance.dayFrom
                onEdited: v => Config.appearance.dayFrom = v || "07:00"
            }
            OptionText {
                label: "The night begins at"
                placeholder: "20:00"
                value: Config.appearance.nightFrom
                onEdited: v => Config.appearance.nightFrom = v || "20:00"
            }
        }
        Note {
            visible: Config.appearance.dayNight === "sun" || Config.nightLight.when === "sun"
            text: Daytime.sun.rise ? `Today the sun rises at ${Qt.formatTime(new Date(Daytime.sun.rise), "HH:mm")} and sets at ${Qt.formatTime(new Date(Daytime.sun.set), "HH:mm")}. Worked out on this computer, for ${Daytime.own ? "the place from the weather settings" : "the main city of your time zone"}.` : "Worked out on this computer, from the place in the weather settings or your time zone."
        }
    }

    SettingsGroup {
        title: "SHAPE & MOTION"

        OptionSlider {
            label: "Corner rounding"
            value: Config.appearance.rounding
            from: 0; to: 2; stepSize: 0.1
            fmt: v => `${v.toFixed(1)}×`
            onMoved: v => Config.appearance.rounding = v
        }

        OptionSlider {
            label: "Spacing"
            value: Config.appearance.spacing
            from: 0.5; to: 2; stepSize: 0.1
            fmt: v => `${v.toFixed(1)}×`
            onMoved: v => Config.appearance.spacing = v
        }

        OptionSlider {
            label: "Animation speed (0 disables)"
            value: Config.appearance.animationSpeed
            from: 0; to: 2; stepSize: 0.1
            fmt: v => v === 0 ? "off" : `${v.toFixed(1)}×`
            onMoved: v => Config.appearance.animationSpeed = v
        }

        OptionSlider {
            label: "Panel opacity"
            value: Config.appearance.panelOpacity
            from: 0.4; to: 1
            onMoved: v => Config.appearance.panelOpacity = v
        }

        OptionSlider {
            label: "Round corners of the screen"
            value: Config.appearance.screenCorners
            from: 0; to: 40; stepSize: 1
            fmt: v => v === 0 ? "off" : `${Math.round(v)}`
            onMoved: v => Config.appearance.screenCorners = Math.round(v)
        }
    }

    SettingsGroup {
        id: others
        title: "COLORS FOR OTHER APPS"
        Component.onCompleted: AppThemes.look()

        Note {
            text: "They follow every theme and wallpaper. The colors go into files of their own, and the config of the app gets a line that loads them. A copy of how it was before is kept next to it."
        }
        Repeater {
            model: AppThemes.all.filter(a => AppThemes.found.includes(a.id) || AppThemes.has(a.id))

            OptionToggle {
                required property var modelData
                label: modelData.name
                desc: modelData.desc
                checked: AppThemes.has(modelData.id)
                onToggled: v => AppThemes.set(modelData.id, v)
            }
        }
        OptionList {
            label: "Your own templates"
            items: Config.appearance.templates
            fields: [{ key: "from", placeholder: "Template, with {{primary}} in it" }, { key: "to", placeholder: "Write it to" }, { key: "run", placeholder: "Then run", part: 0.7 }]
            onEdited: list => Config.appearance.templates = list
        }
    }
}

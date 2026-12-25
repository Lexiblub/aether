import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

ColumnLayout {
    id: page
    spacing: Appearance.padding.large

    property bool mono: false

    // Pipewire's own switch, through WirePlumber. It stays after a restart
    Process {
        running: true
        command: ["wpctl", "settings", "node.features.audio.mono"]
        stdout: StdioCollector {
            onStreamFinished: page.mono = /\btrue\b/.test(text)
        }
    }

    SettingsGroup {
        title: "SEEING"

        OptionSlider {
            label: "Size of the text"
            value: Config.appearance.fontScale
            from: 0.8; to: 1.6; stepSize: 0.05
            fmt: v => `${Math.round(v * 100)}%`
            onMoved: v => Config.appearance.fontScale = v
        }
        OptionSlider {
            label: "Size of the pointer"
            value: Config.appearance.cursorSize
            from: 16; to: 96; stepSize: 4
            fmt: v => `${Math.round(v)}`
            onMoved: v => AppLook.setCursor(Config.appearance.cursorTheme, Math.round(v))
        }
        OptionChoice {
            label: "For color-blind eyes"
            desc: "Moves colors that look the same to you into ones that do not"
            options: Object.keys(Filters.blind)
            names: Filters.blind
            current: Config.filters.blind
            onSelected: v => Config.filters.blind = v
        }
        OptionSlider {
            label: "Less color"
            value: Config.filters.gray
            from: 0; to: 1; stepSize: 0.1
            fmt: v => v === 0 ? "off" : v === 1 ? "gray" : `${Math.round(v * 100)}%`
            onMoved: v => Config.filters.gray = v
        }
        OptionSlider {
            label: "Softer white"
            value: Config.filters.soft
            from: 0; to: 1; stepSize: 0.1
            fmt: v => v === 0 ? "off" : `${Math.round(v * 100)}%`
            onMoved: v => Config.filters.soft = v
        }
        OptionToggle {
            label: "Invert the colors"
            checked: Config.filters.invert
            onToggled: v => Config.filters.invert = v
        }
        RowLayout {
            spacing: Appearance.padding.small
            TextButton {
                icon: "zoom_in"
                text: "Magnify"
                onClicked: Actions.run("zoomIn", "")
            }
            TextButton {
                icon: "zoom_out"
                text: "Less"
                onClicked: Actions.run("zoomOut", "")
            }
            StyledText {
                text: "or Super with = and -"
                color: Theme.overSurfaceVariant
            }
        }
    }

    SettingsGroup {
        title: "MOVING THINGS"

        OptionToggle {
            label: "Without animations"
            desc: "In the shell and for windows"
            checked: Config.appearance.animationSpeed === 0
            onToggled: v => {
                Config.appearance.animationSpeed = v ? 0 : 1;
                HyprConf.set("animations.enabled", !v);
            }
        }
        HyprToggle {
            path: "cursor.persistent_warps"
            label: "Keep the place of the pointer in each window"
        }
    }

    SettingsGroup {
        title: "HEARING"

        OptionToggle {
            label: "Both sides on both ears"
            desc: "Mono sound, for one ear or one earphone"
            checked: page.mono
            onToggled: v => {
                page.mono = v;
                Audio.setMono(v);
            }
        }
        OptionToggle {
            label: "Flash instead of a sound"
            desc: "The edge of the screen lights up when a notification comes"
            checked: Config.notifs.flash
            onToggled: v => Config.notifs.flash = v
        }
    }
}

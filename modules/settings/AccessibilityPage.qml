import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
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
        TextButton {
            icon: "record_voice_over"
            text: "Screen reader on or off"
            onClicked: Actions.run("screenReader", "")
        }
        Note {
            text: "Orca reads out what is on the screen of most programs. It cannot read the panels of Aether yet."
        }
    }

    SettingsGroup {
        id: aloud
        title: "READING ALOUD"

        property var languages: []

        Component.onCompleted: {
            Speech.look();
            Extras.look();
            voices.running = true;
        }

        Process {
            id: voices
            environment: Speech.surroundings
            command: [`${Paths.scripts}/speak.sh`, "--voices"]
            stdout: StdioCollector {
                onStreamFinished: aloud.languages = text.split("\n").filter(l => l).map(l => l.split("\t")).map(([value, name]) => ({ value, name: name || value }))
            }
        }

        Note {
            text: Speech.who ? "Select text in any window, open the launcher and choose 'Read the selected text aloud', or give it a key in Settings, Shortcuts. Again, and it is quiet."
                : "This needs a small program, espeak-ng. Its voice is simple, but it speaks more than 100 languages without the internet."
        }
        TextButton {
            visible: Speech.who === ""
            icon: "download"
            text: "Install espeak-ng"
            onClicked: Extras.install("Read aloud")
        }
        OptionSlider {
            visible: Speech.who !== ""
            label: "Speed"
            value: Config.speech.speed
            from: 80; to: 400; stepSize: 5
            fmt: v => `${Math.round(v)} words a minute`
            onMoved: v => Config.speech.speed = Math.round(v)
        }
        OptionSelect {
            visible: aloud.languages.length > 0
            label: "Language of the voice"
            entries: [{ value: "", name: "As the program likes" }, ...aloud.languages]
            current: Config.speech.language
            onSelected: v => Config.speech.language = v
        }
        OptionText {
            label: "Another voice"
            placeholder: "A command that gets the text as its input"
            value: Config.speech.command
            onEdited: v => {
                Config.speech.command = v;
                Speech.look();
            }
        }
        TextButton {
            visible: Speech.who !== ""
            icon: Speech.speaking ? "stop" : "play_arrow"
            text: Speech.speaking ? "Stop" : "Listen"
            onClicked: Speech.speaking ? Speech.stop() : Speech.say("This is how it sounds. One, two, three, four, five.")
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
            label: "Flash when a notification comes"
            desc: "The edge of the screen lights up"
            checked: Config.notifs.flash
            onToggled: v => Config.notifs.flash = v
        }
    }
}

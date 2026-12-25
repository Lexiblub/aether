import Quickshell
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

    property bool picker: false     // whether the portal asks Aether

    SettingsGroup {
        title: "PICTURES"

        OptionToggle {
            label: "Open them in the editor"
            desc: "To draw on them, cut them or black something out"
            checked: Config.capture.edit
            onToggled: v => Config.capture.edit = v
        }
        OptionToggle {
            label: "Copy them"
            desc: "Paste them into a chat right away"
            checked: Config.capture.copy
            onToggled: v => Config.capture.copy = v
        }
        OptionToggle {
            label: "Show the mouse pointer"
            checked: Config.capture.pointer
            onToggled: v => Config.capture.pointer = v
        }
        OptionText {
            label: "Folder"
            folder: true
            value: Config.capture.folder
            onEdited: v => Config.capture.folder = v || "~/Pictures/Screenshots"
        }
        OptionText {
            label: "Languages for reading text"
            placeholder: "Such as eng+deu. Empty: all that are installed"
            value: Config.capture.languages
            onEdited: v => Config.capture.languages = v
        }
        Note {
            text: "Reading text needs tesseract and the data for your language, such as tesseract-data-deu. Scanning codes needs zbar. Both work on this laptop and send nothing away."
        }
    }

    SettingsGroup {
        title: "COLORS"

        OptionChoice {
            label: "Copy them as"
            options: ["hex", "bare", "rgb", "hsl"]
            names: ({ hex: "#cba6f7", bare: "cba6f7", rgb: "rgb(203, 166, 247)", hsl: "hsl(267, 84%, 81%)" })
            current: Config.capture.colorFormat
            onSelected: v => Config.capture.colorFormat = v
        }
        Flow {
            Layout.fillWidth: true
            visible: Capture.colors.length > 0
            spacing: 6

            Repeater {
                model: Capture.colors

                Rectangle {
                    id: swatch
                    required property string modelData
                    width: 30
                    height: 30
                    radius: 15
                    color: modelData
                    border.width: 1
                    border.color: Theme.outline

                    StateLayer {
                        onClicked: Capture.pick(swatch.color)
                    }
                    Hint {
                        text: swatch.modelData
                    }
                }
            }
            TextButton {
                implicitHeight: 30
                kind: "plain"
                text: "Forget them"
                onClicked: Capture.forgetColors()
            }
        }
    }

    SettingsGroup {
        title: "SHARING THE SCREEN"

        OptionToggle {
            label: "Choose from pictures"
            desc: "When a program wants to see your screen, Aether shows your screens and windows as pictures. Changes xdph.conf, the settings of Hyprland's portal"
            checked: page.picker
            onToggled: v => {
                page.picker = v;
                Quickshell.execDetached([`${Paths.scripts}/share-picker.sh`, v ? "on" : "off"]);
            }

            Process {
                running: true
                command: [`${Paths.scripts}/share-picker.sh`, "state"]
                stdout: StdioCollector {
                    onStreamFinished: page.picker = text.trim() === "on"
                }
            }
        }
        OptionToggle {
            label: "Light around the screen"
            desc: "Lights up your face for the camera, as long as this is on"
            checked: Capture.light
            onToggled: v => Capture.light = v
        }
        OptionToggle {
            label: "Light up while the camera is in use"
            checked: Config.capture.lightWithCamera
            onToggled: v => Config.capture.lightWithCamera = v
        }
        OptionSlider {
            label: "Color of the light"
            value: Config.capture.lightWarmth
            from: 3000; to: 6500; stepSize: 100
            fmt: v => v < 3600 ? "warm" : v < 5200 ? "neutral" : "cold"
            onMoved: v => Config.capture.lightWarmth = Math.round(v)
        }
        OptionSlider {
            label: "Width of the light"
            value: Config.capture.lightWidth
            from: 40; to: 300; stepSize: 10
            fmt: v => `${Math.round(v)}`
            onMoved: v => Config.capture.lightWidth = Math.round(v)
        }
    }

    SettingsGroup {
        title: "VIDEO"

        OptionToggle {
            label: "Record the sound"
            desc: "What you hear"
            checked: Config.capture.sound
            onToggled: v => Config.capture.sound = v
        }
        OptionToggle {
            label: "Record the microphone"
            checked: Config.capture.microphone
            onToggled: v => Config.capture.microphone = v
        }
        OptionToggle {
            label: "Make a GIF"
            desc: "Without sound, and only for short ones"
            checked: Config.capture.gif
            onToggled: v => Config.capture.gif = v
        }
        OptionChoice {
            label: "Pictures per second"
            options: ["15", "30", "60"]
            current: `${Config.capture.frames}`
            onSelected: v => Config.capture.frames = parseInt(v)
        }
        OptionText {
            label: "Folder"
            value: Config.capture.videos
            onEdited: v => Config.capture.videos = v || "~/Videos/Recordings"
        }
        OptionSlider {
            label: "Instant replay"
            value: Config.capture.replay
            from: 0; to: 300; stepSize: 15
            fmt: v => v > 0 ? `the last ${Math.round(v)} s` : "off"
            onMoved: v => Config.capture.replay = Math.round(v)
        }
        Note {
            text: "Instant replay always keeps the last seconds in memory. \"Save the last seconds\" in the launcher makes a video of them. It needs gpu-screen-recorder, and costs some battery."
        }
    }
}

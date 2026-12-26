import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.controlcenter
import qs.services
import qs.utils
import qs.widgets

ColumnLayout {
    spacing: Appearance.padding.large

    SettingsGroup {
        title: "DEVICES AND APPS"

        SoundList {
            Layout.fillWidth: true
            effects: false      // they have groups of their own below
        }
    }

    SettingsGroup {
        title: "EQUALIZER"

        OptionToggle {
            label: "Equalizer"
            desc: "Changes how everything sounds, on the speakers as well as on headphones"
            checked: Config.sound.equalizer
            onToggled: v => Config.sound.equalizer = v
        }
        Flow {
            Layout.fillWidth: true
            visible: Config.sound.equalizer
            spacing: Appearance.padding.small

            Repeater {
                model: Object.keys(SoundEffects.presets)

                TextButton {
                    required property string modelData
                    implicitHeight: 32
                    kind: !Config.sound.headphones && SoundEffects.preset === modelData ? "filled" : "tonal"
                    text: modelData
                    onClicked: SoundEffects.use(modelData)
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            visible: Config.sound.equalizer && !Config.sound.headphones
            spacing: 0

            Repeater {
                model: SoundEffects.places.length

                ColumnLayout {
                    id: band
                    required property int index
                    readonly property real gain: SoundEffects.bands[index]
                    Layout.fillWidth: true
                    spacing: 4

                    StyledText {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: `${band.gain > 0 ? "+" : ""}${Math.round(band.gain)}`
                        font.pixelSize: Appearance.font.small
                        color: Math.round(band.gain) === 0 ? Theme.overSurfaceVariant : Theme.primary
                    }
                    Item {
                        id: track
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: 40
                        implicitHeight: 140
                        readonly property real middle: height / 2
                        readonly property real at: middle - band.gain / 12 * (middle - 6)

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 4
                            height: parent.height
                            radius: 2
                            color: Theme.surfaceContainerHighest
                        }
                        Rectangle {
                            // From the middle to where it is
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 4
                            y: Math.min(track.middle, track.at)
                            height: Math.abs(track.middle - track.at)
                            color: Theme.primary
                        }
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: track.at - height / 2
                            width: 18
                            height: 10
                            radius: 5
                            color: Theme.primary
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            preventStealing: true
                            function choose(y: real): void {
                                SoundEffects.setBand(band.index, Math.round(Math.max(-12, Math.min(12, (track.middle - y) / (track.middle - 6) * 12))));
                            }
                            onPressed: mouse => choose(mouse.y)
                            onPositionChanged: mouse => choose(mouse.y)
                            onDoubleClicked: SoundEffects.setBand(band.index, 0)
                            onWheel: wheel => SoundEffects.setBand(band.index, Math.max(-12, Math.min(12, Math.round(band.gain) + Math.sign(wheel.angleDelta.y))))
                        }
                    }
                    StyledText {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        readonly property int at: SoundEffects.places[band.index]
                        text: at >= 1000 ? `${at / 1000}k` : at
                        font.pixelSize: Appearance.font.small
                        color: Theme.overSurfaceVariant
                    }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            visible: Config.sound.equalizer

            TextButton {
                kind: Config.sound.headphones ? "filled" : "tonal"
                icon: "headphones"
                text: Config.sound.headphones ? Config.sound.headphones.split("/").pop().replace(/\.txt$/i, "") : "A profile for your headphones"
                onClicked: Config.sound.headphones ? Config.sound.headphones = "" : profiles.choose("The profile", ["Profiles (*.txt)"], file => Config.sound.headphones = Paths.shortenHome(file))
            }
            Note {
                text: Config.sound.headphones ? (SoundEffects.profile ? `${SoundEffects.profile.length} filters. Click to take it out again.` : "This file has no filters that Aether knows.")
                    : "Such as the ParametricEQ.txt of the AutoEq project, which measured thousands of headphones."
            }
            FilePicker {
                id: profiles
            }
        }
    }

    SettingsGroup {
        title: "MICROPHONE"

        OptionToggle {
            enabled: SoundEffects.canClean
            label: "Without noise"
            desc: SoundEffects.canClean ? "Others only hear your voice, not the fan, the keyboard or the street. Works in every program" : "Needs the package noise-suppression-for-voice"
            checked: Config.sound.cleanMicrophone
            onToggled: v => Config.sound.cleanMicrophone = v
        }
        OptionToggle {
            label: "Hold a key to talk"
            desc: "The microphone is off, except while you hold the key. Choose it in Settings, Shortcuts: \"Talk while you hold the key\""
            checked: Config.sound.pushToTalk
            onToggled: v => Config.sound.pushToTalk = v
        }
    }

    SettingsGroup {
        title: "VOLUME KEYS"

        OptionSlider {
            label: "Volume step"
            value: Config.sound.step
            from: 1; to: 10; stepSize: 1
            fmt: v => `${Math.round(v)}%`
            onMoved: v => Config.sound.step = Math.round(v)
        }
    }

    SettingsGroup {
        title: "MUSIC"

        OptionToggle {
            label: "Words of the song"
            desc: "In the player that opens from the bar. Asks lrclib.net for each song that you look at there"
            checked: Config.media.lyrics
            onToggled: v => Config.media.lyrics = v
        }
    }
}

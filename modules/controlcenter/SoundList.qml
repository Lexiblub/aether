import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** Speakers, microphones, and the volume of every app. */
StyledRect {
    id: root

    property bool effects: true     // the switches for the equalizer and the microphone

    implicitHeight: col.implicitHeight + Appearance.padding.large * 2
    radius: Appearance.rounding.large
    color: Theme.raised(Theme.surfaceContainerLow)

    // Only while this is shown: their volumes, and how loud the microphone is
    PwObjectTracker {
        objects: [...Audio.outputs, ...Audio.inputs, ...Audio.players, ...Audio.recorders]
    }

    PwNodePeakMonitor {
        id: level
        node: Audio.source
        enabled: root.visible
    }

    component Heading: StyledText {
        Layout.fillWidth: true
        font.pixelSize: Appearance.font.small
        color: Theme.overSurfaceVariant
    }

    component Device: StyledRect {
        id: device

        required property var modelData
        readonly property bool active: modelData.id === (modelData.isSink ? Audio.sink : Audio.source)?.id

        Layout.fillWidth: true
        implicitHeight: 38
        color: active ? Theme.primaryContainer : "transparent"

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Appearance.padding.normal
            anchors.rightMargin: Appearance.padding.normal
            spacing: Appearance.padding.normal

            MaterialIcon {
                text: Audio.symbolOf(device.modelData)
                font.pixelSize: Appearance.font.large
                color: device.active ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
            }
            StyledText {
                Layout.fillWidth: true
                text: Audio.nameOf(device.modelData)
                color: device.active ? Theme.overPrimaryContainer : Theme.overSurface
            }
        }

        StateLayer {
            onClicked: Audio.choose(device.modelData)
        }
    }

    component App: RowLayout {
        id: app

        required property var modelData
        readonly property var audio: modelData.audio

        Layout.fillWidth: true
        spacing: Appearance.padding.small

        AppIcon {
            name: Audio.iconOf(app.modelData)
            symbol: "music_note"
            size: 24
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            StyledText {
                Layout.fillWidth: true
                text: Audio.appOf(app.modelData)
                font.pixelSize: Appearance.font.small
            }
            StyledSlider {
                Layout.fillWidth: true
                implicitHeight: 18
                to: Audio.loudest
                value: app.audio?.volume ?? 0
                opacity: app.audio?.muted ? 0.4 : 1
                onMoved: {
                    app.audio.muted = false;
                    app.audio.volume = value;
                }
            }
        }

        IconButton {
            icon: app.audio?.muted ? (app.modelData.isSink ? "volume_off" : "mic_off") : (app.modelData.isSink ? "volume_up" : "mic")
            iconColor: app.audio?.muted ? Theme.error : Theme.overSurfaceVariant
            iconSize: Appearance.font.large
            onClicked: app.audio.muted = !app.audio.muted
        }
    }

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: Appearance.padding.large
        spacing: Appearance.padding.small

        Heading {
            text: "Play on"
        }
        Repeater {
            model: Audio.outputs
            Device {}
        }

        Heading {
            Layout.topMargin: Appearance.padding.small
            text: "Record with"
            visible: Audio.inputs.length > 0
        }
        Repeater {
            model: Audio.inputs
            Device {}
        }

        RowLayout {
            Layout.fillWidth: true
            visible: Audio.source !== null
            spacing: Appearance.padding.small

            IconButton {
                icon: Audio.micMuted ? "mic_off" : "mic"
                iconColor: Audio.micMuted ? Theme.error : Theme.overSurfaceVariant
                iconSize: Appearance.font.large
                onClicked: Audio.toggleMicMute()
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                StyledSlider {
                    Layout.fillWidth: true
                    implicitHeight: 18
                    value: Audio.source?.audio?.volume ?? 0
                    onMoved: Audio.source.audio.volume = value
                }
                // What it hears right now
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 4
                    radius: 2
                    color: Theme.raised(Theme.surfaceContainerHighest, Theme.surfaceContainerLow)

                    Rectangle {
                        width: parent.width * Math.min(1, Math.sqrt(level.peak ?? 0))
                        height: parent.height
                        radius: 2
                        color: Theme.tertiary
                    }
                }
            }
        }

        Heading {
            Layout.topMargin: Appearance.padding.small
            visible: Audio.players.length > 0
            text: "Playing"
        }
        Repeater {
            model: Audio.players
            App {}
        }

        Heading {
            Layout.topMargin: Appearance.padding.small
            visible: Audio.recorders.length > 0
            text: "Recording"
        }
        Repeater {
            model: Audio.recorders
            App {}
        }

        OptionLine {
            Layout.topMargin: Appearance.padding.small
            text: "Louder than 100%"
            checked: Config.sound.boost
            onToggled: Config.sound.boost = !Config.sound.boost
        }
        OptionLine {
            visible: root.effects
            text: "Equalizer"
            checked: Config.sound.equalizer
            onToggled: Config.sound.equalizer = !Config.sound.equalizer
        }
        OptionLine {
            visible: root.effects && SoundEffects.canClean
            text: "Microphone without noise"
            checked: Config.sound.cleanMicrophone
            onToggled: Config.sound.cleanMicrophone = !Config.sound.cleanMicrophone
        }
    }
}

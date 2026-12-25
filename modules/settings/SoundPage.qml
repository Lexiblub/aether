import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.controlcenter

ColumnLayout {
    spacing: Appearance.padding.large

    SettingsGroup {
        title: "DEVICES AND APPS"

        SoundList {
            Layout.fillWidth: true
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

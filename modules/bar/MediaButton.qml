import QtQuick
import qs.config
import qs.services

BarButton {
    shown: Players.list.length > 0
    icon: Players.isPlaying ? "pause" : "play_arrow"
    fill: 1
    filled: Players.isPlaying
    color: Players.isPlaying ? Theme.overSecondaryContainer : Theme.overSurfaceVariant
    text: vertical ? "" : Players.title
    hint: [Players.title, Players.artist].filter(t => t).join("  ·  ")
    onClicked: openPanel("media", "")
    onRightClicked: Players.next()
    onMiddleClicked: Players.playPause()
    onScrolled: by => Audio.setVolume(Audio.volume + by * Config.sound.step / 100)
}

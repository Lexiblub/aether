import QtQuick
import qs.config
import qs.services
import qs.widgets

IconButton {
    icon: Players.isPlaying ? "pause" : "music_note"
    active: Players.isPlaying
    activeColor: Theme.secondaryContainer
    onClicked: Players.playPause()
}

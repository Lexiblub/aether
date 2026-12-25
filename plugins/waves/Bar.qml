import QtQuick
import qs.services
import qs.modules.bar

/** In the bar: a few of them, while something plays. A click opens the music panel. */
BarItem {
    id: root
    shown: Players.isPlaying && (waves.main?.on ?? false)

    Item {
        implicitWidth: 34
        implicitHeight: 26

        Waves {
            id: waves
            anchors.fill: parent
            anchors.margins: 5
            visible: true
            watching: Players.isPlaying
            count: 6
            gap: 2
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.openPanel("media", "")
        }
    }
}

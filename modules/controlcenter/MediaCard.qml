import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

StyledRect {
    implicitHeight: 84
    radius: Appearance.rounding.large
    color: Theme.surfaceContainerHigh

    RowLayout {
        anchors.fill: parent
        anchors.margins: Appearance.padding.normal
        spacing: Appearance.padding.normal

        ClippingRectangle {
            implicitWidth: 60
            implicitHeight: 60
            radius: Appearance.rounding.normal
            color: Theme.surfaceContainerHighest

            Image {
                anchors.fill: parent
                source: Players.artUrl
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }

            MaterialIcon {
                anchors.centerIn: parent
                visible: !Players.artUrl
                text: "music_note"
                color: Theme.overSurfaceVariant
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            StyledText {
                Layout.fillWidth: true
                text: Players.title
                font.weight: 600
            }
            StyledText {
                Layout.fillWidth: true
                text: Players.artist
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
        }

        IconButton {
            icon: "skip_previous"
            onClicked: Players.previous()
        }
        IconButton {
            icon: Players.isPlaying ? "pause" : "play_arrow"
            active: true
            fill: 1
            onClicked: Players.playPause()
        }
        IconButton {
            icon: "skip_next"
            onClicked: Players.next()
        }
    }
}

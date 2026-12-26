import Quickshell.Services.Mpris
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** What plays, how far it is, and the buttons for it. */
ColumnLayout {
    id: root

    property bool large: false
    readonly property var player: Players.active
    readonly property bool hasTime: (player?.lengthSupported ?? false) && (player?.length ?? 0) > 0

    spacing: Appearance.padding.small

    // Ask how far it is only while this is visible
    property bool counted: false
    function count(on: bool): void {
        if (on !== counted) {
            Players.watchers += on ? 1 : -1;
            counted = on;
        }
    }
    onVisibleChanged: count(visible)
    Component.onCompleted: count(visible)
    Component.onDestruction: count(false)

    RowLayout {
        Layout.fillWidth: true
        spacing: Appearance.padding.normal

        ClippingRectangle {
            implicitWidth: root.large ? 132 : 60
            implicitHeight: implicitWidth
            radius: Appearance.rounding.normal
            color: Theme.raised(Theme.surfaceContainerHighest)

            Image {
                anchors.fill: parent
                source: Players.artUrl
                sourceSize: Qt.size(320, 320)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            MaterialIcon {
                anchors.centerIn: parent
                visible: !Players.artUrl
                text: "music_note"
                font.pixelSize: root.large ? 48 : Appearance.font.larger
                color: Theme.overSurfaceVariant
            }
            StateLayer {
                visible: root.player?.canRaise ?? false
                onClicked: {
                    root.player.raise();
                    Visibilities.closeAllPanels();
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            StyledText {
                Layout.fillWidth: true
                text: Players.title
                font.weight: 600
                font.pixelSize: root.large ? Appearance.font.large : Appearance.font.normal
                wrapMode: root.large ? Text.Wrap : Text.NoWrap
                maximumLineCount: 2
            }
            StyledText {
                Layout.fillWidth: true
                visible: text !== ""
                text: Players.artist
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
            StyledText {
                Layout.fillWidth: true
                visible: root.large && text !== ""
                text: root.player?.trackAlbum ?? ""
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }

            // Which player, if there are several
            RowLayout {
                visible: Players.list.length > 1 || root.large
                spacing: 4

                AppIcon {
                    name: Windows.icon(root.player?.desktopEntry || root.player?.identity || "")
                    symbol: "music_note"
                    size: Appearance.font.large
                }
                StyledText {
                    text: Players.nameOf(root.player)
                    font.pixelSize: Appearance.font.small
                    color: Theme.primary
                }
                IconButton {
                    visible: Players.list.length > 1
                    implicitHeight: 22
                    icon: "swap_horiz"
                    iconSize: Appearance.font.large
                    onClicked: Players.nextPlayer()
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        visible: root.hasTime
        spacing: Appearance.padding.small

        StyledText {
            text: Players.time(root.player?.position ?? 0)
            font.pixelSize: Appearance.font.small
            color: Theme.overSurfaceVariant
        }
        StyledSlider {
            id: seek
            Layout.fillWidth: true
            implicitHeight: 14
            enabled: root.player?.canSeek ?? false
            to: Math.max(1, root.player?.length ?? 1)
            Binding on value {
                when: !seek.pressed
                value: root.player?.position ?? 0
            }
            onPressedChanged: {
                if (!pressed && root.player)
                    root.player.position = value;
            }
        }
        StyledText {
            text: Players.time(root.player?.length ?? 0)
            font.pixelSize: Appearance.font.small
            color: Theme.overSurfaceVariant
        }
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: Appearance.padding.small

        IconButton {
            visible: root.player?.shuffleSupported ?? false
            icon: "shuffle"
            iconSize: Appearance.font.large
            iconColor: root.player?.shuffle ? Theme.primary : Theme.overSurfaceVariant
            onClicked: root.player.shuffle = !root.player.shuffle
        }
        IconButton {
            icon: "skip_previous"
            fill: 1
            onClicked: Players.previous()
        }
        IconButton {
            icon: Players.isPlaying ? "pause" : "play_arrow"
            active: true
            onClicked: Players.playPause()
        }
        IconButton {
            icon: "skip_next"
            fill: 1
            onClicked: Players.next()
        }
        IconButton {
            visible: root.player?.loopSupported ?? false
            icon: root.player?.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
            iconSize: Appearance.font.large
            iconColor: root.player?.loopState === MprisLoopState.None ? Theme.overSurfaceVariant : Theme.primary
            onClicked: Players.cycleLoop()
        }
    }
}

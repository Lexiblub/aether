import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** The player, its volume, and the words of the song. */
Panel {
    id: win

    name: "media"
    implicitWidth: 420
    implicitHeight: Math.min(layout.implicitHeight + padding * 2, room * 0.86)
    nextToBar: true

    readonly property bool busy: Players.active !== null || Plugins.active.some(p => Plugins.mains[p.id]?.playing)
    readonly property bool singing: Config.media.lyrics && win.visible
    onSingingChanged: Lyrics.wanted = singing
    Component.onCompleted: Lyrics.wanted = singing
    Component.onDestruction: Lyrics.wanted = false

    ColumnLayout {
        id: layout
        width: parent.width
        spacing: Appearance.padding.normal

        PlayerView {
            Layout.fillWidth: true
            visible: Players.active !== null
            large: true
        }

        Repeater {
            // From extensions, such as the radio
            model: Plugins.active.map(p => p.id).filter(id => Plugins.mains[id]?.media)

            Loader {
                required property string modelData
                Layout.fillWidth: true
                visible: (Plugins.mains[modelData]?.playing ?? win.busy) && item?.implicitHeight > 0
                sourceComponent: Plugins.mains[modelData]?.media ?? null
            }
        }

        StyledText {
            visible: !win.busy
            Layout.alignment: Qt.AlignHCenter
            Layout.margins: Appearance.padding.large
            text: "Nothing plays right now"
            color: Theme.overSurfaceVariant
        }

        StyledSlider {
            Layout.fillWidth: true
            implicitHeight: 26
            visible: Players.active?.volumeSupported ?? false
            icon: "music_note"
            value: Players.active?.volume ?? 0
            onMoved: Players.active.volume = value
        }

        ListView {
            id: words

            readonly property int now: Lyrics.lineAt(Players.active?.position ?? 0)

            Layout.fillWidth: true
            visible: count > 0
            implicitHeight: 220
            clip: true
            model: Lyrics.lines
            currentIndex: now
            preferredHighlightBegin: height * 0.35
            preferredHighlightEnd: height * 0.5
            highlightRangeMode: Lyrics.timed ? ListView.ApplyRange : ListView.NoHighlightRange
            highlightMoveDuration: Appearance.anim.normal

            delegate: StyledText {
                required property var modelData
                required property int index

                width: words.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                topPadding: 3
                bottomPadding: 3
                text: modelData.text || "♪"
                font.weight: index === words.now ? 700 : 400
                color: index === words.now ? Theme.primary : Theme.overSurfaceVariant

                TapHandler {
                    enabled: Lyrics.timed && (Players.active?.canSeek ?? false)
                    onTapped: Players.active.position = modelData.at
                }
            }
        }

        StyledText {
            visible: win.singing && Lyrics.status !== "" && Players.active !== null
            Layout.alignment: Qt.AlignHCenter
            text: Lyrics.status
            font.pixelSize: Appearance.font.small
            color: Theme.overSurfaceVariant
        }

        TextButton {
            visible: !Config.media.lyrics && Players.active !== null
            Layout.alignment: Qt.AlignHCenter
            kind: "plain"
            icon: "lyrics"
            text: "Show the words, from lrclib.net"
            onClicked: Config.media.lyrics = true
        }
    }
}

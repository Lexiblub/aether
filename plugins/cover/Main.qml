import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.utils

/** Gives the cover of the song to Schemes, which makes the colors from it. */
Scope {
    id: root

    // Some players write each cover into the same file, so the song counts, too
    readonly property string song: !Players.isPlaying || !/^(https|file):/.test(Players.artUrl) ? "" : Players.artUrl + (Players.artUrl.startsWith("file:") ? Players.title : "")

    onSongChanged: pause.restart()
    Component.onCompleted: pause.restart()
    Component.onDestruction: Schemes.instead = ""
    Timer {
        // The next song comes in several steps. And a pause of a few seconds changes nothing
        id: pause
        interval: root.song ? 1000 : 15000
        onTriggered: root.song ? root.fetch() : Schemes.instead = ""
    }

    function fetch(): void {
        fetcher.running = false;
        fetcher.file = `${Paths.runtime}/aether-cover/${Qt.md5(song)}`;
        fetcher.running = true;
    }
    Process {
        id: fetcher
        property string file
        command: ["sh", "-c", `umask 077; folder=\${1%/*}; mkdir -p "$folder" && find "$folder" -type f ! -path "$1" -delete; [ -s "$1" ] && exit
            case $2 in
                file:*) cp -- "$3" "$1" ;;
                *) curl -sS --fail --location --proto =https --max-time 10 --max-filesize 5000000 -o "$1" -- "$2" ;;
            esac`, "sh", file, Players.artUrl, decodeURIComponent(Players.artUrl.replace(/^file:\/\//, ""))]
        onExited: code => {
            if (code === 0 && root.song)
                Schemes.instead = file;
        }
    }
}

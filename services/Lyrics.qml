pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config

/**
 * Words of the song that plays, from lrclib.net. Off until you turn it on, and only
 * asked while someone looks at them: the site learns which songs you listen to.
 */
Singleton {
    id: root

    property bool wanted: false             // the words are on screen
    property list<var> lines: []            // { at (seconds), text }
    property bool timed: false
    property string status: ""              // why there are none

    readonly property string song: Players.active ? `${Players.artist}\n${Players.title}` : ""
    property string loaded: ""              // the song that the words belong to, or will belong to
    property bool silent: false             // the site did not answer

    readonly property bool allowed: wanted && Config.media.lyrics
    onAllowedChanged: {
        if (silent)
            loaded = "";        // try again
        moment.restart();
    }
    onSongChanged: {
        loaded = status = "";
        lines = [];
        moment.restart();
    }

    Timer {
        // Players tell the title and the artist one after the other, and you may skip some songs
        id: moment
        interval: 400
        onTriggered: root.look()
    }

    function look(): void {
        if (request.running || !allowed || !song || song === loaded)
            return;
        loaded = song;
        lines = [];
        silent = false;
        status = Players.artist ? "Looking for the words…" : "No words found for this song";
        if (!Players.artist)
            return;
        const p = Players.active;
        const query = { artist_name: Players.artist, track_name: Players.title, album_name: p.trackAlbum ?? "", duration: p.lengthSupported ? Math.round(p.length) : "" };
        request.command = ["curl", "-sf", "--max-time", "10", "-H", "User-Agent: aether-shell",
            `https://lrclib.net/api/get?${Object.keys(query).filter(k => query[k]).map(k => `${k}=${encodeURIComponent(query[k])}`).join("&")}`];
        request.running = true;
    }

    Process {
        id: request
        stdout: StdioCollector {
            id: answer
        }
        onExited: code => {
            if (root.loaded === root.song) {
                root.read(code === 0 ? answer.text : "");
                root.silent = code !== 0 && code !== 22;        // 22: it knows no such song
                if (root.silent)
                    root.status = "lrclib.net does not answer";
            }
            root.look();        // the next song started meanwhile
        }
    }

    function read(text: string): void {
        let found = {};
        try {
            found = JSON.parse(text);
        } catch (e) {}
        const list = [];
        for (const line of (found.syncedLyrics ?? "").split("\n")) {
            const m = line.match(/^\[(\d+):(\d+(?:\.\d+)?)\]\s*(.*)$/);
            if (m)
                list.push({ at: +m[1] * 60 + +m[2], text: m[3] });
        }
        timed = list.length > 0;
        lines = timed ? list : (found.plainLyrics ?? "").split("\n").map(l => ({ at: 0, text: l })).filter((l, i, all) => all.length > 1);
        status = lines.length ? "" : found.instrumental ? "Instrumental" : "No words found for this song";
    }

    /** The line that is sung at a position of the song, or -1. */
    function lineAt(position: real): int {
        if (!timed)
            return -1;
        let i = lines.findIndex(l => l.at > position + 0.2);
        return (i < 0 ? lines.length : i) - 1;
    }
}

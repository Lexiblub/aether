import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.services

/** One question at a time, with songrec. */
Scope {
    id: root

    property string song: ""            // the last answer
    readonly property bool listening: ear.running

    function ask(): void {
        if (listening) {
            ear.running = false;
            return;
        }
        ear.running = true;
        Indicator.say("music_cast", "Listening…");
    }

    Process {
        id: ear
        readonly property string device: Plugins.option("song", "device", "")
        command: ["timeout", "45", "songrec", "recognize", ...(device ? ["--audio-device", device] : [])]
        stdout: StdioCollector {
            onStreamFinished: root.song = text.trim().split("\n")[0]
        }
        onStarted: root.song = ""
        onExited: code => {
            if (code === 127)
                Indicator.say("music_off", "songrec is not installed");
            else if (root.song)
                told.running = true;
            else if (code !== 15)
                Indicator.say("music_off", "Could not recognize it");
        }
    }

    Process {
        id: told
        command: ["notify-send", "--app-name=Music", "--icon=audio-x-generic", "--action=web=Find it", "--action=copy=Copy", "--", root.song, "This is playing"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() === "web")
                    Apps.openWith(Config.launcher.searchUrl + encodeURIComponent(root.song));
                else if (text.trim() === "copy")
                    Apps.copy(root.song);
            }
        }
    }

    readonly property list<var> actions: [
        { id: "song", name: "What song is this?", desc: "Listens for a few seconds and asks Shazam", symbol: "music_cast", words: "shazam recognize music", run: () => ask() }
    ]
    readonly property list<var> tiles: [
        { id: "song", name: "What song is this?", icon: () => "music_cast", sub: () => listening ? "Listening…" : song || "Click to listen", on: () => listening, run: () => ask() }
    ]
}

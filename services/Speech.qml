pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/** Reads text aloud: what you selected, or an answer of the assistant. See scripts/speak.sh. */
Singleton {
    id: root

    property string who: ""                     // the program that does it, "" if there is none
    readonly property alias speaking: voice.running

    function look(): void {
        finder.running = true;
    }
    Component.onCompleted: look()

    /** Reads this. If something is being read already, that stops. */
    function say(text: string): void {
        voice.running = false;
        voice.text = plain(text);
        if (voice.text)
            Qt.callLater(() => voice.running = true);
    }

    function stop(): void {
        voice.running = false;
    }

    /** The selected text. Again, and it is quiet. */
    function selection(): void {
        if (speaking)
            stop();
        else
            selected.running = true;
    }

    /** Without the signs that are only for the eyes. */
    function plain(text: string): string {
        return text.replace(/```[^]*?(```|$)/g, "\n").replace(/!?\[([^\]\n]*)\]\(\S+?\)/g, "$1").replace(/https?:\/\/([^\s\/]+)\S*/g, "$1")
            .replace(/^\s*([#>*-]+|\d+\.)\s+/gm, "").replace(/[*_`|~]+/g, " ").trim();
    }

    readonly property var surroundings: Config.speech.command ? { AETHER_SPEAK: Config.speech.command } : {}

    Process {
        id: selected
        command: ["timeout", "3", "wl-paste", "--primary", "--no-newline", "--type", "text"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text.trim())
                    Indicator.say("text_select_start", "Select some text first");
                else
                    root.say(text);
            }
        }
    }

    Process {
        id: voice
        property string text: ""
        environment: root.surroundings
        command: [`${Paths.scripts}/speak.sh`, `${Config.speech.speed}`, Config.speech.language]
        stdinEnabled: true
        onStarted: {
            write(text);
            stdinEnabled = false;
        }
        onRunningChanged: {
            if (!running)
                stdinEnabled = true;
        }
        onExited: code => {
            if (code !== 4)
                return;
            Indicator.say("voice_over_off", "This needs espeak-ng");
            Visibilities.open("settings", "access");       // where you can install it
        }
    }

    Process {
        id: finder
        environment: root.surroundings
        command: [`${Paths.scripts}/speak.sh`, "--who"]
        stdout: StdioCollector {
            onStreamFinished: root.who = text.trim()
        }
    }
}

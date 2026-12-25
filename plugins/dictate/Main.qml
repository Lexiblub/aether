import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

/** Once to start, once more when you are done. The text goes to the window that you are in. */
Scope {
    id: root

    readonly property string script: Plugins.path("dictate", "dictate.sh")
    readonly property string sound: `${Paths.runtime}/aether-dictate.wav`
    readonly property bool listening: ear.running
    readonly property bool writing: hand.running

    property bool dropped: false        // the cross was pressed

    function toggle(): void {
        dropped = false;
        if (listening)
            ear.signal(2);          // so that it finishes the file
        else if (!writing)
            ear.running = true;
    }

    function cancel(): void {
        dropped = true;
        ear.signal(2);
        hand.running = false;
    }

    Process {
        id: ear
        command: [root.script, "listen", root.sound]
        onExited: code => {
            if (root.dropped)
                Quickshell.execDetached(["rm", "-f", root.sound]);
            else if (code === 127)
                Indicator.say("mic_off", "pw-record is not installed");
            else
                hand.running = true;
        }
    }

    Process {
        id: hand
        command: [root.script, "write", root.sound, Plugins.option("dictate", "language", "") || "auto", Paths.expandHome(Plugins.option("dictate", "model", ""))]
        stdout: StdioCollector {
            onStreamFinished: {
                const said = text.trim();
                if (said)
                    Apps.insert(said);
                else if (!root.dropped && !trouble.text.trim())
                    Indicator.say("mic_off", "There was nothing to hear");
            }
        }
        stderr: StdioCollector {
            id: trouble
        }
        onExited: code => {
            if (trouble.text.trim())
                Indicator.say("mic_off", trouble.text.trim());
        }
    }

    readonly property list<var> actions: [
        { id: "dictate", name: "Dictate", desc: "Speak instead of typing. Once more when you are done", symbol: "mic", words: "speech voice text whisper talk write", run: () => toggle() }
    ]
    readonly property list<var> tiles: [
        { id: "dictate", name: "Dictate", icon: () => "mic", sub: () => listening ? "Listening" : writing ? "Writing it down" : "Speak instead of typing", on: () => listening || writing, run: () => toggle() }
    ]

    // So that you know that it listens
    LazyLoader {
        active: root.listening || root.writing

        PanelWindow {
            screen: Windows.screen
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "aether-osd"
            WlrLayershell.layer: WlrLayer.Overlay
            anchors.bottom: true
            margins.bottom: 60 + ScreenKeyboard.height
            implicitWidth: row.implicitWidth + 28
            implicitHeight: 52

            StyledRect {
                anchors.fill: parent
                radius: Appearance.rounding.full
                color: Theme.panel(Theme.surfaceContainer)
                border.width: 1
                border.color: Theme.outlineVariant

                RowLayout {
                    id: row
                    anchors.centerIn: parent
                    spacing: Appearance.padding.small

                    MaterialIcon {
                        text: root.listening ? "mic" : "edit_note"
                        color: root.listening ? Theme.error : Theme.primary
                    }
                    StyledText {
                        text: root.listening ? "Speak now" : "Writing it down…"
                    }
                    TextButton {
                        visible: root.listening
                        kind: "filled"
                        text: "Done"
                        onClicked: root.toggle()
                    }
                    IconButton {
                        icon: "close"
                        onClicked: root.cancel()
                    }
                }
            }
        }
    }
}

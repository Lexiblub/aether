pragma Singleton
import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.config
import qs.utils

/** The short message at the bottom of the screen, such as the volume after a key press. */
Singleton {
    id: root

    property bool visible: false
    property var what: ({})         // { icon, text } or { icon, value, muted }

    function say(icon: string, text: string): void {
        show({ icon, text });
    }

    function level(icon: string, value: real, muted: bool): void {
        if (!Visibilities.controlcenter)    // its sliders show the same
            show({ icon, value, muted });
    }

    function show(message): void {
        what = message;
        visible = true;
        gone.restart();
    }

    Timer {
        id: gone
        interval: Config.osd.timeout
        onTriggered: root.visible = false
    }

    // ----- where the pointer is -----

    property var spot: null         // { x, y } while the rings around it are shown

    function findPointer(): void {
        Hypr.json("cursorpos", p => {
            spot = p;
            found.restart();
        });
    }

    Timer {
        id: found
        interval: 1300
        onTriggered: root.spot = null
    }

    // ----- which workspace this is -----

    Connections {
        target: Hyprland
        enabled: Config.osd.workspace
        function onFocusedWorkspaceChanged(): void {
            const w = Hyprland.focusedWorkspace;
            if (w && Visibilities.current !== "overview")
                root.say("grid_view", w.id > 0 ? `Workspace ${Windows.numberOf(w.id)}` : w.name);
        }
    }

    Connections {
        target: Audio
        function onVolumeAdjusted(): void {
            root.level(Icons.volume(Audio.volume, Audio.muted), Audio.volume, Audio.muted);
        }
        function onMicAdjusted(): void {
            root.say(Audio.micMuted ? "mic_off" : "mic", Audio.micMuted ? "Microphone off" : "Microphone on");
        }
    }

    Connections {
        target: Brightness
        function onAdjusted(): void {
            root.level(Icons.brightness(Brightness.value), Brightness.value, false);
        }
    }

    Connections {
        target: KeyboardLight
        function onAdjusted(): void {
            root.level(KeyboardLight.value > 0 ? "backlight_high" : "backlight_low", KeyboardLight.value, false);
        }
    }
}

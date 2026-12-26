pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick

/** Who listens, watches or sees your screen right now. */
Singleton {
    id: root

    // Apps that record from a microphone. Not those that only record what the speakers play.
    readonly property list<var> listeners: Audio.recorders.filter(n =>
        n.properties["stream.monitor"] !== "true" && n.properties["stream.capture.sink"] !== "true"
        && !/^(quickshell|cava|pavucontrol|peak detect)/i.test(Audio.appOf(n)))
    readonly property list<string> micApps: names(listeners.map(n => Audio.appOf(n)))
    readonly property bool mic: listeners.length > 0

    PwObjectTracker {
        // What an app is called and what it records is only known while someone asks
        objects: [...Audio.recorders, ...root.watchers]
    }

    // Through the camera portal, or straight from the device. Whoever receives your shared
    // screen looks the same, so do not take that for the camera.
    readonly property int videoReceiver: PwNodeType.Video | PwNodeType.Stream | PwNodeType.Source
    readonly property list<var> watchers: screen ? [] : Pipewire.nodes.values.filter(n => n.type === videoReceiver)
    property list<string> deviceApps: []
    readonly property list<string> cameraApps: names([...watchers.map(n => Audio.appOf(n)), ...deviceApps])
    readonly property bool camera: cameraApps.length > 0

    // Hyprland tells when someone starts to receive pictures of the screen
    property var sharing: ({})              // name -> how often
    readonly property bool screen: Object.keys(sharing).length > 0

    function names(list): list<string> {
        return list.filter((n, i) => n && list.indexOf(n) === i);
    }

    Connections {
        target: Hyprland

        function onRawEvent(event): void {
            if (event.name === "screencastv2") {
                const [state, , ...rest] = event.data.split(",");
                const name = rest.join(",") || "An app";
                if (/quickshell|aether/i.test(name))
                    return;
                const now = Object.assign({}, root.sharing);
                if (state === "1")
                    now[name] = true;
                else
                    delete now[name];
                root.sharing = now;
            } else if (event.name === "openwindow" || event.name === "closewindow") {
                look.restart();
            }
        }
    }

    // Many apps open the camera themselves, and nobody sends a message about it. Calls
    // use the microphone too, so look while that is on, and when windows come and go.
    onMicChanged: look.restart()

    Timer {
        id: look
        interval: 2500
        onTriggered: finder.running = true
    }

    Timer {
        interval: 10000
        running: root.mic || root.deviceApps.length > 0
        repeat: true
        onTriggered: finder.running = true
    }

    Process {
        id: finder
        // Which programs of yours have a camera open. Reads /proc, asks no one.
        command: ["sh", "-c", `
            [ -e /dev/video0 ] || exit 0
            for p in $(find /proc/[0-9]*/fd -maxdepth 1 -lname '/dev/video*' 2>/dev/null | cut -d/ -f3 | sort -u); do
                cat /proc/$p/comm
            done | grep -vxE 'pipewire|wireplumber' | sort -u`]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = text.split("\n").filter(l => l);
                if (found.join() !== root.deviceApps.join())
                    root.deviceApps = found;
            }
        }
    }
}

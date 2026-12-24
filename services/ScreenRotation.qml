pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/** Turns the screen when the laptop is turned or folded. */
Singleton {
    id: root

    property bool available: false          // the laptop has a tilt sensor
    property string orientation: "normal"   // normal | left-up | bottom-up | right-up
    readonly property bool auto: Config.rotation.auto

    function toggleAuto(): void {
        Config.rotation.auto = !Config.rotation.auto;
    }

    function rotate(to: string): void {
        orientation = to;
        apply.tries = 0;
        apply.running = false;
        apply.running = true;
    }

    Process {
        id: apply
        property int tries: 0
        command: [`${Paths.scripts}/rotate.sh`, root.orientation, Config.rotation.output]
        // Hyprland can be too busy to answer, for example while the laptop wakes up
        onExited: code => {
            if (code !== 0 && ++tries < 5)
                again.restart();
        }
    }

    Timer {
        id: again
        interval: 2000
        onTriggered: apply.running = true
    }

    Connections {
        target: Hyprland

        function onRawEvent(event): void {
            // A config reload puts the screen back to its normal position
            if (event.name === "configreloaded" && root.orientation !== "normal")
                root.rotate(root.orientation);
        }
    }

    // ----- tilt sensor -----

    Timer {
        // Some sensors show up a while after login. Give up after a minute.
        property int tries: 0
        interval: 10000
        running: !root.available && tries < 6
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            tries++;
            probe.running = true;
        }
    }

    Process {
        id: probe
        command: ["busctl", "--system", "get-property", "net.hadess.SensorProxy", "/net/hadess/SensorProxy",
            "net.hadess.SensorProxy", "HasAccelerometer"]
        stdout: StdioCollector {
            onStreamFinished: root.available = text.trim() === "b true"
        }
    }

    Process {
        // Only runs while needed: it keeps the sensor awake
        running: root.available && root.auto
        command: ["monitor-sensor", "--accel"]
        stdout: SplitParser {
            // "=== Has accelerometer (orientation: normal, ..." and then
            // "    Accelerometer orientation changed: left-up"
            onRead: line => {
                const side = line.match(/orientation(?: changed)?: (normal|left-up|bottom-up|right-up)/)?.[1];
                if (side) {
                    settle.side = side;
                    settle.restart();
                }
            }
        }
    }

    Timer {
        id: settle
        property string side: ""
        interval: 400 // skip the sides it only passes on the way
        onTriggered: root.rotate(side)
    }
}

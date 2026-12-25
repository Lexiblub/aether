pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/**
 * As bright as the room, for laptops with a light sensor. If you change the brightness
 * yourself, it learns that you want it a bit brighter or darker than others.
 */
Singleton {
    id: root

    property bool available: false
    readonly property bool on: Config.power.autoBrightness && available && Brightness.available
    property real lux: -1
    property real offset: memory.value.offset ?? 0

    /** Eyes count in powers of ten: a cellar has 5 lux, a room 100, an office 500, the shade outside 5000. */
    function level(light: real): real {
        return 0.08 + 0.92 * Math.pow(Math.min(1, Math.log10(1 + light) / 3.7), 1.3);
    }

    readonly property real wanted: Math.max(0.03, Math.min(1, level(lux) + offset))

    onWantedChanged: {
        if (on && !fade.running && Math.abs(wanted - Brightness.value) > 0.06)
            settle.start();
    }

    Timer {
        // A shadow that passes by does not count
        id: settle
        interval: 1500
        onTriggered: {
            if (root.on && Math.abs(root.wanted - Brightness.value) > 0.06)
                fade.start();
        }
    }

    Timer {
        id: fade
        interval: 90
        repeat: true
        onTriggered: {
            const left = root.wanted - Brightness.value;
            if (!root.on || Math.abs(left) < 0.02)
                return stop();
            Brightness.adapt(Brightness.value + Math.sign(left) * Math.min(Math.abs(left), 0.025));
        }
    }

    Connections {
        target: Brightness
        enabled: root.on && root.lux >= 0

        function onAdjusted(): void {
            fade.stop();
            settle.stop();
            root.offset = Math.max(-0.6, Math.min(0.6, Brightness.value - root.level(root.lux)));
            memory.save({ offset: root.offset });
        }
    }

    StateFile {
        id: memory
        name: "brightness"
        value: ({})
    }

    Process {
        running: true
        command: ["busctl", "--system", "get-property", "net.hadess.SensorProxy", "/net/hadess/SensorProxy", "net.hadess.SensorProxy", "HasAmbientLight"]
        stdout: StdioCollector {
            onStreamFinished: root.available = text.trim() === "b true"
        }
    }

    Process {
        // Only while it is switched on: it keeps the sensor awake
        running: root.on && !Visibilities.locked
        command: ["monitor-sensor", "--light"]
        stdout: SplitParser {
            // "=== Has ambient light sensor (value: 12.0, unit: lux)", "    Light changed: 13.0 (lux)"
            onRead: line => {
                const m = line.match(/(?:value|Light changed): ([\d.]+)/);
                if (m)
                    root.lux = parseFloat(m[1]);
            }
        }
    }
}

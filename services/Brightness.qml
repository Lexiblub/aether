pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property real value: 0.5
    readonly property bool available: maxRaw > 0
    property int maxRaw: 0

    signal adjusted()

    function set(v: real): void {
        value = Math.max(0.01, Math.min(1, v));
        setProc.command = ["brightnessctl", "-q", "set", `${Math.round(value * 100)}%`];
        setProc.running = true;
        adjusted();
    }

    function increment(): void { set(value + 0.05); }
    function decrement(): void { set(value - 0.05); }

    Process {
        id: setProc
    }

    Process {
        id: getProc
        running: true
        command: ["brightnessctl", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                // device,class,current,percent%,max
                const parts = text.trim().split(",");
                if (parts.length >= 5) {
                    root.maxRaw = parseInt(parts[4]) || 0;
                    const pct = parseInt(parts[3]) || 0;
                    root.value = pct / 100;
                }
            }
        }
    }
}

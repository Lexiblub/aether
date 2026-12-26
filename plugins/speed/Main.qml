import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.utils

/** speed.sh measures, only when you ask for it. */
Scope {
    id: root

    property var now: ({})              // { delay, down, up } as far as it is known
    property string part: ""            // what is being measured: delay, down, up
    property bool failed: false
    readonly property var past: memory.value       // { at, network, delay, down, up }, the newest first

    StateFile {
        id: memory
        name: "speed"
        value: []
    }

    function start(): void {
        if (tester.running)
            return;
        now = {};
        failed = false;
        part = "delay";
        tester.running = true;
    }
    Process {
        id: tester
        command: [Plugins.path("speed", "speed.sh")]
        stdout: SplitParser {
            onRead: line => {
                const [what, value] = line.split(" ");
                if (!["delay", "down", "up"].includes(what))
                    return;
                root.now = Object.assign({}, root.now, { [what]: parseFloat(value) });
                root.part = ({ delay: "down", down: "up", up: "" })[what];
            }
        }
        onExited: {
            root.part = "";
            if (!root.now.down) {
                root.failed = true;
                return;
            }
            memory.save([Object.assign({ at: Date.now(), network: Network.ethernet ? "Cable" : Network.ssid }, root.now), ...root.past].slice(0, 20));
        }
    }

    function rate(bits: real): string {
        return bits >= 1e9 ? `${(bits / 1e9).toFixed(2)} Gbit/s` : bits >= 1e7 ? `${Math.round(bits / 1e6)} Mbit/s` : `${(bits / 1e6).toFixed(1)} Mbit/s`;
    }

    readonly property var actions: [
        { id: "speedTest", name: "Speed test", desc: "How fast is this network?", symbol: "speed", words: "internet bandwidth ping wifi slow", run: () => Visibilities.toggle("speed", "") }
    ]
    readonly property var tiles: [
        { id: "speedTest", name: "Speed test", icon: () => "speed", sub: () => past.length ? rate(past[0].down) : "Not yet", on: () => part !== "", run: () => Visibilities.open("speed", "") }
    ]

    LazyLoader {
        active: Visibilities.current === "speed"
        SpeedPanel {
            main: root
        }
    }
}

pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

/** CPU, memory and temperature. Only measures while the control center shows them. */
Singleton {
    id: root

    property real cpu: 0          // 0..1
    property real memUsed: 0      // bytes
    property real memTotal: 1
    readonly property real mem: memTotal > 0 ? memUsed / memTotal : 0
    property real temp: 0         // °C, 0 = unavailable
    property int fan: 0           // turns a minute, 0 = it stands still, or there is none

    property real lastTotal: 0
    property real lastIdle: 0
    property int samples: 0

    property int watchers: 0         // others that show them: the bar, the task manager
    readonly property bool watching: (Visibilities.controlcenter || watchers > 0) && !Visibilities.locked
    onWatchingChanged: samples = lastTotal = 0

    Timer {
        // CPU use is the difference between two readings, so take the second one soon
        interval: root.samples < 2 ? 500 : 3000
        running: root.watching
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            cpuFile.reload();
            memFile.reload();
            if (tempFile.path)
                tempFile.reload();
            if (fanFile.path)
                fanFile.reload();
        }
    }

    FileView {
        id: cpuFile
        path: "/proc/stat"
        onLoaded: {
            const line = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
            const total = line.reduce((a, b) => a + b, 0);
            const idle = line[3] + (line[4] ?? 0);
            const dTotal = total - root.lastTotal;
            const dIdle = idle - root.lastIdle;
            if (root.lastTotal > 0 && dTotal > 0)
                root.cpu = Math.max(0, Math.min(1, 1 - dIdle / dTotal));
            root.lastTotal = total;
            root.lastIdle = idle;
            root.samples++;
        }
    }

    FileView {
        id: memFile
        path: "/proc/meminfo"
        onLoaded: {
            const t = text();
            const total = parseInt(t.match(/MemTotal:\s+(\d+)/)?.[1] ?? "1") * 1024;
            const avail = parseInt(t.match(/MemAvailable:\s+(\d+)/)?.[1] ?? "0") * 1024;
            root.memTotal = total;
            root.memUsed = total - avail;
        }
    }

    FileView {
        id: tempFile
        path: ""
        printErrors: false
        onLoaded: root.temp = (parseInt(text().trim()) || 0) / 1000
        onLoadFailed: root.temp = 0
    }

    FileView {
        id: fanFile
        path: ""
        printErrors: false
        onLoaded: root.fan = parseInt(text().trim()) || 0
        onLoadFailed: root.fan = 0
    }

    // thermal_zone0 is often the Wi-Fi card or the case. Find the processor.
    Process {
        running: true
        command: ["sh", "-c", `
            for f in /sys/class/hwmon/hwmon*/fan1_input; do [ -r "$f" ] && { echo "fan $f"; break; }; done
            for d in /sys/class/hwmon/hwmon*; do
                case "$(cat "$d/name" 2>/dev/null)" in
                    coretemp|k10temp|zenpower|cpu_thermal) echo "$d/temp1_input"; exit ;;
                esac
            done
            for d in /sys/class/thermal/thermal_zone*; do
                case "$(cat "$d/type" 2>/dev/null)" in
                    x86_pkg_temp|cpu*|CPU*) echo "$d/temp"; exit ;;
                esac
            done`]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                fanFile.path = lines.find(l => l.startsWith("fan "))?.slice(4) ?? "";
                tempFile.path = lines.find(l => l.startsWith("/")) ?? "";
            }
        }
    }

    function fmtBytes(b: real): string {
        if (b >= 1024 ** 3) return `${(b / 1024 ** 3).toFixed(1)} GiB`;
        if (b >= 1024 ** 2) return `${(b / 1024 ** 2).toFixed(0)} MiB`;
        return `${(b / 1024).toFixed(0)} KiB`;
    }
}

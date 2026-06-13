pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property real cpu: 0          // 0..1
    property real memUsed: 0      // bytes
    property real memTotal: 1
    readonly property real mem: memTotal > 0 ? memUsed / memTotal : 0
    property real temp: 0         // °C, 0 = unavailable

    property var lastTotal: 0
    property var lastIdle: 0

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            cpuFile.reload();
            memFile.reload();
            tempFile.reload();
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
        path: "/sys/class/thermal/thermal_zone0/temp"
        onLoaded: root.temp = (parseInt(text().trim()) || 0) / 1000
        onLoadFailed: root.temp = 0
    }

    function fmtBytes(b: real): string {
        if (b >= 1024 ** 3) return `${(b / 1024 ** 3).toFixed(1)} GiB`;
        if (b >= 1024 ** 2) return `${(b / 1024 ** 2).toFixed(0)} MiB`;
        return `${(b / 1024).toFixed(0)} KiB`;
    }
}

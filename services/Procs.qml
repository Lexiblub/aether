pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

/** The running programs and how much they use. Only measures while someone watches. */
Singleton {
    id: root

    property int watchers: 0

    // { pid, parent, name, cpu: share of the whole processor, mem: bytes that only it uses }
    property var list: []

    // The last two minutes, the newest at the end
    readonly property int length: 60
    property list<real> cpu: []
    property list<real> mem: []
    property list<real> down: []        // bytes per second
    property list<real> up: []
    property list<real> read: []
    property list<real> written: []
    property list<real> cores: []       // now, one value for each
    property real swap: 0
    property int gpu: -1                // percent, -1 = unknown

    property var before: ({})
    property var totals: null

    onWatchersChanged: {
        if (watchers === 0) {
            list = [];
            before = {};
            totals = null;
        }
    }

    function stop(pid: int, force: bool): void {
        stopper.createObject(root, { pid, force });
    }

    Component {
        id: stopper

        Process {
            id: job
            property int pid
            property bool force: false
            running: true
            command: ["sh", "-c", 'kill "$1" "$2" 2>/dev/null || ! [ -d "/proc/$2" ]', "sh", force ? "-KILL" : "-TERM", `${pid}`]
            onExited: code => {
                // Still there: it belongs to the system, and polkit asks for your password
                if (code !== 0) {
                    Auth.explain(`Aether stops ${root.list.find(p => p.pid === job.pid)?.name ?? "a program"}, which belongs to the system.`);
                    Quickshell.execDetached(["pkexec", "kill", job.force ? "-KILL" : "-TERM", `${job.pid}`]);
                }
                destroy();
            }
        }
    }

    /** Adds up everything that belongs to an app: its windows, tabs and helpers. */
    function byApp(all): var {
        const parents = {}, groups = {};
        for (const p of all)
            parents[p.pid] = p;
        const top = p => {
            // Up to the program that was started by the session, a shell or the launcher
            let at = p;
            for (let i = 0; i < 30; i++) {
                const up = parents[at.parent];
                if (!up || up.pid === 1 || /^(systemd|Hyprland|\.?quickshell.*|qs|uwsm|init|login|\(sd-pam\))$/.test(up.name))
                    break;
                at = up;
            }
            return at;
        };
        for (const p of all) {
            const head = top(p);
            const g = groups[head.pid] = groups[head.pid] ?? { pid: head.pid, name: head.name, cpu: 0, mem: 0, count: 0, state: head.state };
            g.cpu += p.cpu;
            g.mem += p.mem;
            g.count++;
        }
        return Object.keys(groups).map(k => groups[k]);
    }

    function add(name: string, value: real): void {
        root[name] = [...root[name], value].slice(-length);
    }

    Timer {
        interval: root.totals ? 2000 : 400      // two readings make the first result
        running: root.watchers > 0 && !Visibilities.locked
        repeat: true
        triggeredOnStart: true
        onTriggered: reader.running = true
    }

    Process {
        id: reader
        // One small program reads all of /proc in one go
        command: ["sh", "-c", `
            awk 'FILENAME ~ /statm$/ { split(FILENAME, f, "/"); print "m", f[3], ($2 - $3) * 4096; next } { print "p", $0 }' /proc/[0-9]*/stat /proc/[0-9]*/statm 2>/dev/null
            sed -n 's/^cpu/c /p' /proc/stat
            sed -n 's/^\\(MemTotal\\|MemAvailable\\|SwapTotal\\|SwapFree\\): */i \\1 /p' /proc/meminfo
            sed 1,2d /proc/net/dev | sed 's/^/n /'
            awk '$3 ~ /^(sd[a-z]+|nvme[0-9]+n[0-9]+|mmcblk[0-9]+|vd[a-z]+)$/ { print "d", $6, $10 }' /proc/diskstats
            for f in /sys/class/drm/card*/device/gpu_busy_percent; do [ -r "$f" ] && echo "g $(cat "$f")" && break; done`]
        stdout: StdioCollector {
            onStreamFinished: root.digest(text)
        }
    }

    function digest(text: string): void {
        const now = Date.now(), ticks = {}, memory = {}, info = {}, processors = [], programs = [];
        let received = 0, sent = 0, read = 0, written = 0;
        for (const line of text.split("\n")) {
            const kind = line[0];
            if (kind === "p") {
                const open = line.indexOf("("), close = line.lastIndexOf(")");
                const f = line.slice(close + 2).split(" ");
                const pid = parseInt(line.slice(2, open));
                ticks[pid] = parseInt(f[11]) + parseInt(f[12]);
                programs.push({ pid, parent: parseInt(f[1]), name: line.slice(open + 1, close), state: f[0] });
            } else if (kind === "m") {
                const f = line.split(" ");
                memory[f[1]] = parseFloat(f[2]);
            } else if (kind === "c") {
                const f = line.slice(2).trim().split(/\s+/).map(Number);
                const v = processors.length ? f.slice(1) : f;       // "cpu", then "cpu0", "cpu1"...
                processors.push({ all: v.slice(0, 8).reduce((a, b) => a + b, 0), idle: v[3] + v[4] });
            } else if (kind === "i") {
                const f = line.split(" ");
                info[f[1]] = parseFloat(f[2]) * 1024;
            } else if (kind === "n") {
                const f = line.slice(2).trim().split(/[:\s]+/);
                if (!/^(lo|docker|veth|br-|virbr|tun|wg)/.test(f[0])) {
                    received += parseFloat(f[1]);
                    sent += parseFloat(f[9]);
                }
            } else if (kind === "d") {
                const f = line.split(" ");
                read += parseFloat(f[1]) * 512;
                written += parseFloat(f[2]) * 512;
            } else if (kind === "g") {
                gpu = parseInt(line.slice(2));
            }
        }
        const last = totals;
        const next = { at: now, processors, received, sent, read, written };
        if (last && last.processors.length === processors.length) {
            const seconds = Math.max(0.1, (now - last.at) / 1000);
            const busy = processors.map((p, i) => {
                const all = p.all - last.processors[i].all;
                return all > 0 ? Math.max(0, 1 - (p.idle - last.processors[i].idle) / all) : 0;
            });
            const all = Math.max(1, processors[0].all - last.processors[0].all);
            cores = busy.slice(1);
            add("cpu", busy[0]);
            add("mem", info.MemTotal ? 1 - info.MemAvailable / info.MemTotal : 0);
            add("down", Math.max(0, received - last.received) / seconds);
            add("up", Math.max(0, sent - last.sent) / seconds);
            add("read", Math.max(0, read - last.read) / seconds);
            add("written", Math.max(0, written - last.written) / seconds);
            swap = info.SwapTotal ? 1 - info.SwapFree / info.SwapTotal : 0;
            list = programs.filter(p => p.pid !== 2 && p.parent !== 2)      // those are parts of the kernel
                .map(p => Object.assign(p, { cpu: before[p.pid] === undefined ? 0 : Math.max(0, ticks[p.pid] - before[p.pid]) / all, mem: memory[p.pid] ?? 0 }));
        }
        before = ticks;
        totals = next;
    }
}

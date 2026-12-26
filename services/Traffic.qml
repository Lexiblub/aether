pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/**
 * How much data each network used, month by month. The kernel counts anyway. This only reads
 * its counters when the network changes and every ten minutes. Off until you switch it on.
 */
Singleton {
    id: root

    readonly property string network: Network.ssid || (Network.ethernet ? "Cable" : Network.other ? "Mobile" : "")
    property string counted: ""         // the network that the next bytes belong to

    // { boot, last: { wlan0: [received, sent] }, months: { "2026-12": { "Home": [received, sent] } }, told }
    property var memory: Object.assign({ boot: "", last: {}, months: {}, told: "" }, file.value)

    /** [{ name, down, up, before: all of the month before }], the biggest first. */
    readonly property var list: {
        const now = memory.months[monthOf(0)] ?? {}, then = memory.months[monthOf(1)] ?? {};
        return Object.keys(Object.assign({}, now, then)).map(name => ({ name, down: now[name]?.[0] ?? 0, up: now[name]?.[1] ?? 0, before: (then[name]?.[0] ?? 0) + (then[name]?.[1] ?? 0) }))
            .sort((a, b) => b.down + b.up - a.down - a.up || b.before - a.before);
    }

    function monthOf(back: int): string {
        const d = new Date();
        d.setDate(1);
        d.setMonth(d.getMonth() - back);
        return Qt.formatDate(d, "yyyy-MM");
    }

    // Its name comes a moment later than the connection
    onNetworkChanged: settle.restart()
    Timer {
        id: settle
        interval: 2000
        onTriggered: root.read()
    }

    function read(): void {
        if (Config.network.count)
            counters.reload();
    }

    function forget(): void {
        file.save({ boot: memory.boot, last: memory.last, months: {}, told: "" });
        memory = file.value;
    }

    StateFile {
        id: file
        name: "traffic"
        value: ({})
    }

    FileView {
        id: boot
        path: "/proc/sys/kernel/random/boot_id"
        blockLoading: true
    }

    Timer {
        interval: 600000
        running: Config.network.count && root.network !== ""
        repeat: true
        onTriggered: root.read()
    }

    FileView {
        id: counters
        path: Config.network.count ? "/proc/net/dev" : ""
        onLoaded: root.digest(text())
    }

    function digest(text: string): void {
        const same = memory.boot === boot.text().trim(), last = {};
        // The very first time, nobody knows which network the bytes so far belong to
        const grown = (now, old) => old !== undefined && now >= old ? now - old : memory.boot ? now : 0;
        let down = 0, up = 0;
        for (const line of text.split("\n").slice(2)) {
            const f = line.trim().split(/[:\s]+/);
            // Only real cards. A VPN or a container would count everything twice
            if (!/^(wl|en|eth|ww|usb)/.test(f[0]))
                continue;
            const now = [parseFloat(f[1]), parseFloat(f[9])];
            const old = same ? memory.last[f[0]] ?? [] : [];
            down += grown(now[0], old[0]);
            up += grown(now[1], old[1]);
            last[f[0]] = now;
        }
        const owner = counted || network;
        counted = network;
        const months = Object.assign({}, memory.months), key = monthOf(0);
        if (owner && down + up > 0) {
            const mine = Object.assign({}, months[key]);
            mine[owner] = [(mine[owner]?.[0] ?? 0) + down, (mine[owner]?.[1] ?? 0) + up];
            months[key] = mine;
        }
        for (const old of Object.keys(months).sort().slice(0, -12))
            delete months[old];
        const all = months[key]?.[owner];
        let told = memory.told;
        if (Config.network.limit > 0 && all && all[0] + all[1] >= Config.network.limit * 1e9 && told !== `${key} ${owner}`) {
            // Only where it matters: not at home
            teller.used = SystemStats.fmtBytes(all[0] + all[1]);
            teller.network = owner;
            teller.running = true;
            told = `${key} ${owner}`;
        }
        memory = { boot: boot.text().trim(), last, months, told };
        file.save(memory);
    }

    Process {
        id: teller
        property string used: ""
        property string network: ""
        command: ["sh", "-c", `busctl get-property org.freedesktop.NetworkManager /org/freedesktop/NetworkManager org.freedesktop.NetworkManager Metered | grep -qE '^u [13]$' &&
            exec notify-send --app-name=Wi-Fi --icon=network-wireless -- "$1 used this month" "The limited network $2 is over your limit"`, "sh", used, network]
    }
}

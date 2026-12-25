import Quickshell
import Quickshell.Io
import QtQuick
import qs.services

/** Asks 'tailscale status' while the panel or the launcher shows it. Nothing runs in between. */
Scope {
    id: root

    property var list: []               // { id, name, system, address, on, exit, self }
    property string state: ""           // Running, Stopped, NeedsLogin, "" = not known yet
    property string problem: ""
    readonly property var through: list.find(d => d.through) ?? null      // the way into the internet
    readonly property bool shown: Visibilities.current === "tailscale"

    onShownChanged: if (shown)
        look()
    function look(): void {
        if (!looker.running)
            looker.running = true;
    }
    Process {
        id: looker
        command: ["tailscale", "status", "--json"]
        stdout: StdioCollector {
            id: said
        }
        stderr: StdioCollector {
            id: complaint
        }
        onExited: code => {
            try {
                const all = JSON.parse(said.text), row = (d, self) => ({
                    id: `${d.ID}`, name: (d.DNSName || d.HostName || "").split(".")[0], system: `${d.OS ?? ""}`, address: d.TailscaleIPs?.[0] ?? "", on: self || d.Online === true, exit: d.ExitNodeOption === true, through: d.ExitNode === true, self
                });
                root.state = all.BackendState;
                root.list = [...(all.Self ? [row(all.Self, true)] : []), ...Object.values(all.Peer ?? {}).map(d => row(d, false)).filter(d => d.address).sort((a, b) => b.on - a.on || a.name.localeCompare(b.name))];
                root.problem = "";
            } catch (e) {
                root.list = [];
                root.state = "";
                root.problem = code === 127 || /not found|No such file/.test(complaint.text) ? "Tailscale is not installed" : "Tailscale does not run: sudo systemctl enable --now tailscaled";
            }
        }
    }

    // ----- what can be done -----

    function run(command: var, done: string): void {
        worker.done = done;
        worker.command = command;
        worker.running = true;
    }
    Process {
        id: worker
        property string done
        stderr: StdioCollector {
            id: trouble
        }
        onExited: code => {
            const why = trouble.text.trim();
            if (code === 0)
                Indicator.say("hub", done);
            else if (/denied|operator|permission|sudo/i.test(why))
                Quickshell.execDetached(["notify-send", "--app-name=Tailscale", "--icon=network-vpn", "--", "Tailscale only obeys the administrator", "Once, in a terminal: sudo tailscale set --operator=$USER"]);
            else
                Quickshell.execDetached(["notify-send", "--app-name=Tailscale", "--icon=network-vpn", "--", "That did not work", why.slice(0, 300)]);
            root.look();
        }
    }
    function go(device: var): void {
        run(["tailscale", "set", `--exit-node=${device?.address ?? ""}`], device ? `Through ${device.name} now` : "Straight into the internet");
    }
    function send(device: var, file: string): void {
        Indicator.say("upload_file", `Sending to ${device.name}`);
        run(["tailscale", "file", "cp", file, `${device.address}:`], `Sent to ${device.name}`);
    }

    function symbol(d: var): string {
        return /android|ios/i.test(d.system) ? "smartphone" : /tvos/i.test(d.system) ? "tv" : /linux/i.test(d.system) && !d.self ? "dns" : "computer";
    }

    readonly property var actions: [
        { id: "tailscale", name: "Tailscale", desc: "Your other devices", symbol: "hub", words: "vpn tailnet exit node ssh", run: () => Visibilities.toggle("tailscale", "") }
    ]
    readonly property var tiles: [
        { id: "tailscale", name: "Tailscale", icon: () => "hub", sub: () => through ? `Through ${through.name}` : Vpn.list.find(v => v.own === "tailscale")?.on ? "On" : "Off", on: () => Vpn.list.find(v => v.own === "tailscale")?.on ?? false, run: () => Visibilities.open("tailscale", "") }
    ]

    // The launcher asks once each time it opens
    readonly property var memory: ({ asked: false })
    readonly property bool open: Visibilities.launcher
    onOpenChanged: memory.asked = false
    function results(text: string): var {
        const words = text.match(/^ts\b\s*(.*)$/i);
        if (!words)
            return [];
        if (!memory.asked) {
            memory.asked = true;
            Qt.callLater(look);
        }
        if (!list.length)
            return [{ name: problem || "One moment…", symbol: "hub", stay: true, run: () => {} }];
        return Plugins.rank(words[1], list.filter(d => !d.self), d => [d.name, d.system, d.address]).map(r => r.item).map(d => ({
            name: d.name, desc: `${d.address}  ·  ${d.on ? "Enter copies it" : "Not here now"}`, symbol: symbol(d), run: () => Apps.copy(d.address),
            more: () => [{ name: "Log in with SSH", symbol: "terminal", run: () => Apps.terminal(["ssh", d.address], false) }]
        }));
    }

    LazyLoader {
        active: root.shown
        TailscalePanel {
            main: root
        }
    }
}

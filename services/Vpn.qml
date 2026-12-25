pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

/**
 * VPN connections: those of NetworkManager (OpenVPN, WireGuard and others), and programs that
 * bring their own, such as Tailscale. Looks when a list is open, and after a change.
 */
Singleton {
    id: root

    property list<var> list: []         // { id, name, kind, on, own: the program, "" for NetworkManager }
    readonly property bool active: list.some(v => v.on)
    readonly property string names: list.filter(v => v.on).map(v => v.name).join(", ")
    property string busy: ""            // the one that is being switched
    property string error: ""
    property var askFor: null           // the one that wants a password

    // Programs with a connection of their own: how to see if it is on, and how to switch it
    readonly property list<var> programs: [
        { id: "tailscale", name: "Tailscale", state: "tailscale status --json --peers=false | grep -q '\"BackendState\": *\"Running\"'", on: ["tailscale", "up"], off: ["tailscale", "down"] },
        { id: "mullvad", name: "Mullvad", state: "mullvad status | grep -q ^Connected", on: ["mullvad", "connect"], off: ["mullvad", "disconnect"] },
        { id: "warp-cli", name: "Cloudflare WARP", state: "warp-cli status | grep -qw Connected", on: ["warp-cli", "connect"], off: ["warp-cli", "disconnect"] },
        { id: "nordvpn", name: "NordVPN", state: "nordvpn status | grep -q 'Status: Connected'", on: ["nordvpn", "connect"], off: ["nordvpn", "disconnect"] }
    ]

    Component.onCompleted: refresh()

    function refresh(): void {
        finder.running = true;
    }

    function toggle(vpn): void {
        if (busy)
            return;
        busy = vpn.id;
        error = "";
        askFor = null;
        const program = programs.find(p => p.id === vpn.own);
        switcher.vpn = vpn;
        switcher.password = "";
        switcher.command = program ? (vpn.on ? program.off : program.on) : ["nmcli", "connection", vpn.on ? "down" : "up", "uuid", vpn.id];
        switcher.running = true;
    }

    /** The password goes through stdin, never argv: any user can read argv. */
    function login(password: string): void {
        const vpn = askFor;
        askFor = null;
        busy = vpn.id;
        switcher.vpn = vpn;
        switcher.password = password;
        switcher.command = ["nmcli", "--ask", "connection", "up", "uuid", vpn.id];
        switcher.running = true;
    }

    /** Adds one from a file: .conf is WireGuard, .ovpn is OpenVPN. */
    function add(file: string): void {
        // NetworkManager would switch it on now, and after every start
        importer.command = ["sh", "-c", `
            out=$(nmcli connection import type "$1" file "$2") || exit 1
            id=$(printf %s "$out" | grep -oE "[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}")
            nmcli connection modify uuid "$id" connection.autoconnect no
            nmcli connection down uuid "$id" >/dev/null 2>&1; true`, "sh", /\.ovpn$/i.test(file) ? "openvpn" : "wireguard", file];
        importer.running = true;
    }

    function remove(vpn): void {
        importer.command = ["nmcli", "connection", "delete", "uuid", vpn.id];
        importer.running = true;
    }

    Process {
        id: finder
        environment: Network.untranslated
        command: ["sh", "-c", `
            nmcli -t -f UUID,TYPE,ACTIVE,NAME connection show
            echo ---
            ${root.programs.map(p => `command -v ${p.id} >/dev/null && { ${p.state} && echo "${p.id}:yes" || echo "${p.id}:no"; }`).join("\n")}
            true`]
        stdout: StdioCollector {
            onStreamFinished: {
                const [own, programs] = Network.sections(text);
                root.list = [
                    ...own.filter(f => ["vpn", "wireguard"].includes(f[1])).map(f => ({ id: f[0], name: f[3], kind: f[1] === "wireguard" ? "WireGuard" : "VPN", on: f[2] === "yes", own: "" })),
                    ...programs.map(f => ({ id: f[0], name: root.programs.find(p => p.id === f[0]).name, kind: "Program", on: f[1] === "yes", own: f[0] }))
                ];
            }
        }
    }

    Process {
        id: switcher
        property var vpn: null
        property string password: ""
        environment: Network.untranslated
        stdinEnabled: true
        stderr: StdioCollector { id: problem }
        stdout: StdioCollector {}
        onStarted: {
            if (password)
                write(`\u0015${password}\n`);
            password = "";
        }
        onExited: code => {
            root.busy = "";
            if (code !== 0) {
                if (/secrets were required|no secrets|password/i.test(problem.text) && !vpn.own)
                    root.askFor = vpn;
                else
                    root.error = problem.text.trim().split("\n").pop().replace(/^Error: /, "").slice(0, 200) || "It did not work";
            }
            root.refresh();
        }
    }

    Process {
        id: importer
        environment: Network.untranslated
        stderr: StdioCollector { id: importProblem }
        onExited: code => {
            root.error = code === 0 ? "" : importProblem.text.trim().split("\n").pop().replace(/^Error: /, "").slice(0, 200);
            root.refresh();
        }
    }
}

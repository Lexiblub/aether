pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property bool wifiEnabled: true
    property bool ethernet: false
    property bool connected: ethernet || ssid.length > 0
    property string ssid: ""
    property int strength: 0
    property list<var> networks: []   // { ssid, signal, secure, active }
    property bool scanning: false

    function refresh(): void {
        statusProc.running = true;
        radioProc.running = true;
    }

    function scan(): void {
        scanning = true;
        scanProc.running = true;
    }

    function toggleWifi(): void {
        toggleProc.command = ["nmcli", "radio", "wifi", wifiEnabled ? "off" : "on"];
        toggleProc.running = true;
    }

    /** Password goes through stdin (nmcli --ask), never argv — argv is world-readable. */
    function connect(ssidName: string, password: string): void {
        connectProc.command = password.length > 0
            ? ["nmcli", "--ask", "device", "wifi", "connect", ssidName]
            : ["nmcli", "device", "wifi", "connect", ssidName];
        connectProc.pendingPassword = password;
        connectProc.running = true;
    }

    function disconnect(): void {
        toggleProc.command = ["sh", "-c", "nmcli -t -f NAME,TYPE connection show --active | awk -F: '$2==\"802-11-wireless\"{print $1; exit}' | xargs -r -d '\\n' nmcli connection down"];
        toggleProc.running = true;
    }

    // Re-query on any NetworkManager event (debounced)
    Process {
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser {
            onRead: debounce.restart()
        }
    }

    Timer {
        id: debounce
        interval: 400
        onTriggered: root.refresh()
    }

    Timer {
        interval: 100
        running: true
        onTriggered: root.refresh()
    }

    Process {
        id: statusProc
        command: ["sh", "-c", "nmcli -t -f ACTIVE,SIGNAL,SSID dev wifi | grep '^yes' | head -n1; echo '---'; nmcli -t -f TYPE,STATE device status | grep '^ethernet:connected' | head -n1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [wifiLine, ethLine] = text.split("---").map(s => s.trim());
                if (wifiLine) {
                    const parts = wifiLine.split(":");
                    root.strength = parseInt(parts[1]) || 0;
                    root.ssid = parts.slice(2).join(":");
                } else {
                    root.ssid = "";
                    root.strength = 0;
                }
                root.ethernet = (ethLine ?? "").length > 0;
            }
        }
    }

    Process {
        id: radioProc
        command: ["nmcli", "radio", "wifi"]
        stdout: StdioCollector {
            onStreamFinished: root.wifiEnabled = text.trim() === "enabled"
        }
    }

    Process {
        id: scanProc
        command: ["nmcli", "-t", "-f", "ACTIVE,SIGNAL,SECURITY,SSID", "dev", "wifi", "list", "--rescan", "yes"]
        stdout: StdioCollector {
            onStreamFinished: {
                const seen = new Set();
                const nets = [];
                for (const line of text.trim().split("\n")) {
                    const p = line.split(":");
                    if (p.length < 4)
                        continue;
                    const ssid = p.slice(3).join(":");
                    if (!ssid || seen.has(ssid))
                        continue;
                    seen.add(ssid);
                    nets.push({
                        ssid,
                        active: p[0] === "yes",
                        signal: parseInt(p[1]) || 0,
                        secure: p[2].length > 0 && p[2] !== "--"
                    });
                }
                nets.sort((a, b) => (b.active - a.active) || (b.signal - a.signal));
                root.networks = nets;
                root.scanning = false;
            }
        }
        onExited: root.scanning = false
    }

    Process {
        id: toggleProc
        onExited: root.refresh()
    }

    Process {
        id: connectProc
        property string pendingPassword: ""
        stdinEnabled: true
        onStarted: {
            if (pendingPassword.length > 0) {
                write(pendingPassword + "\n");
                pendingPassword = "";
            }
        }
        onExited: {
            root.refresh();
            root.scan();
        }
    }
}

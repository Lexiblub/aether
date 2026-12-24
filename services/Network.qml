pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property bool wifiEnabled: true
    property bool ethernet: false
    readonly property bool connected: ethernet || ssid.length > 0
    property string ssid: ""
    property int strength: 0
    property string wifiDevice: ""
    property list<var> networks: []   // { ssid, signal, secure, enterprise, saved, active }
    property bool scanning: false

    property string connecting: ""    // network that is being connected to
    property string failed: ""        // network that the last attempt failed for...
    property string error: ""         // ...and why

    // nmcli translates its output ("yes" is "ja" in German), so ask for the original
    readonly property var untranslated: ({ LC_ALL: "C.UTF-8", LANGUAGE: "" })

    // nmcli -t puts a colon between fields, and a backslash before a colon inside one
    function fields(line: string): list<string> {
        const out = [""];
        for (let i = 0; i < line.length; i++) {
            if (line[i] === "\\" && i + 1 < line.length)
                out[out.length - 1] += line[++i];
            else if (line[i] === ":")
                out.push("");
            else
                out[out.length - 1] += line[i];
        }
        return out;
    }

    // Splits the output of several commands, separated by a "---" line
    function sections(text: string): var {
        const out = [[]];
        for (const line of text.split("\n")) {
            if (line === "---")
                out.push([]);
            else if (line)
                out[out.length - 1].push(fields(line));
        }
        return out;
    }

    function refresh(): void {
        statusProc.running = true;
    }

    function scan(): void {
        scanning = true;
        scanProc.running = true;
    }

    function toggleWifi(): void {
        actionProc.command = ["nmcli", "radio", "wifi", wifiEnabled ? "off" : "on"];
        actionProc.running = true;
    }

    /** The password goes through stdin (nmcli --ask), never argv: any user can read argv. */
    function connect(name: string, password: string): void {
        if (connectProc.running)
            return;
        connecting = name;
        failed = "";
        connectProc.command = ["nmcli", ...(password ? ["--ask"] : []), "--wait", "40", "device", "wifi", "connect", name];
        connectProc.password = password;
        connectProc.running = true;
    }

    function disconnect(): void {
        actionProc.command = ["nmcli", "device", "disconnect", wifiDevice];
        actionProc.running = true;
    }

    function explain(message: string): string {
        if (/secrets were required|password|psk|key-mgmt/i.test(message))
            return "Wrong password";
        if (/no network with ssid/i.test(message))
            return "Out of range";
        if (/time[d-]* ?out/i.test(message))
            return "No answer from the network";
        return message.trim().split("\n").pop().replace(/^Error: /, "") || "Could not connect";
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
        running: true
        onTriggered: root.refresh()
    }

    // NetworkManager sends no event when the signal gets stronger or weaker
    Timer {
        interval: 60000
        running: root.ssid.length > 0 && !Visibilities.locked
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: statusProc
        environment: root.untranslated
        command: ["sh", "-c", `
            nmcli radio wifi; echo ---
            nmcli -t -f ACTIVE,SIGNAL,SSID device wifi list --rescan no; echo ---
            nmcli -t -f TYPE,STATE,DEVICE device status`]
        stdout: StdioCollector {
            onStreamFinished: {
                const [radio, wifi, devices] = root.sections(text);
                const active = wifi?.find(f => f[0] === "yes");
                root.wifiEnabled = radio[0]?.[0] === "enabled";
                root.ssid = active?.[2] ?? "";
                root.strength = parseInt(active?.[1]) || 0;
                root.ethernet = devices?.some(f => f[0] === "ethernet" && f[1] === "connected") ?? false;
                root.wifiDevice = devices?.find(f => f[0] === "wifi")?.[2] ?? "";
            }
        }
    }

    Process {
        id: scanProc
        environment: root.untranslated
        command: ["sh", "-c", `
            nmcli -t -f ACTIVE,SIGNAL,SECURITY,SSID device wifi list --rescan yes; echo ---
            nmcli -t -f TYPE,NAME connection show`]
        stdout: StdioCollector {
            onStreamFinished: {
                const [found, profiles] = root.sections(text);
                const saved = (profiles ?? []).filter(f => f[0] === "802-11-wireless").map(f => f[1]);
                const nets = [];
                for (const [active, signal, security, ssid] of found) {
                    // One network can have many access points. nmcli lists the best one first.
                    if (!ssid || nets.some(n => n.ssid === ssid))
                        continue;
                    nets.push({
                        ssid,
                        active: active === "yes",
                        signal: parseInt(signal) || 0,
                        secure: security.length > 0 && security !== "--",
                        enterprise: security.includes("802.1X"),
                        saved: saved.includes(ssid)
                    });
                }
                nets.sort((a, b) => (b.active - a.active) || (b.signal - a.signal));
                root.networks = nets;
            }
        }
        onExited: root.scanning = false
    }

    Process {
        id: actionProc
        onExited: root.refresh()
    }

    Process {
        id: connectProc
        property string password: ""
        environment: root.untranslated
        stdinEnabled: true
        stderr: StdioCollector {
            id: connectError
        }
        onStarted: {
            if (password)
                write(password + "\n");
            password = "";
        }
        onExited: code => {
            if (code !== 0) {
                root.error = root.explain(connectError.text);
                root.failed = root.connecting;
            }
            root.connecting = "";
            root.refresh();
            root.scan();
        }
    }
}

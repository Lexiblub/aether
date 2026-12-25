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
        // Qt puts leftovers, not undefined, into [a, b, c] = list if the list is too short
        return [...out, [], [], []];
    }

    function refresh(): void {
        statusProc.running = true;
    }

    /** Lists the networks known already, then looks for new ones, which takes a few seconds. */
    function scan(): void {
        scanning = true;
        listProc.rescan = false;
        listProc.running = true;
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
        connectProc.questions = 0;
        connectProc.isNew = !networks.find(n => n.ssid === name)?.saved;
        connectProc.running = true;
    }

    function disconnect(): void {
        actionProc.command = ["nmcli", "device", "disconnect", wifiDevice];
        actionProc.running = true;
    }

    /** NetworkManager saves a new network at once, wrong password included. This removes it again. */
    function forget(name: string): void {
        Quickshell.execDetached(["sh", "-c", `
            nmcli -t -f UUID,TYPE,TIMESTAMP connection show | sed -n 's/:802-11-wireless:0$//p' |
                while read -r id; do
                    [ "$(nmcli -e no -g 802-11-wireless.ssid connection show "$id")" = "$1" ] &&
                        nmcli connection delete uuid "$id"
                done`, "sh", name]);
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

    // The card needs a moment to come on before it can look for networks
    onWifiEnabledChanged: wifiEnabled ? switchedOn.restart() : networks = []

    Timer {
        id: switchedOn
        interval: 3000
        onTriggered: root.scan()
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
        id: listProc
        property bool rescan: false
        environment: root.untranslated
        command: ["sh", "-c", `
            nmcli -t -f ACTIVE,SIGNAL,SECURITY,SSID device wifi list --rescan ${rescan ? "yes" : "no"}; echo ---
            nmcli -t -f UUID,TYPE connection show | sed -n 's/:802-11-wireless$//p' |
                xargs -r nmcli -g 802-11-wireless.ssid connection show`]
        stdout: StdioCollector {
            onStreamFinished: {
                const [found, profiles] = root.sections(text);
                const saved = (profiles ?? []).map(f => f[0]);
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
                // Signals change all the time. By bars and name, the list stays calm.
                const bars = n => Math.floor(n.signal / 20);
                nets.sort((a, b) => (b.active - a.active) || (b.saved - a.saved)
                    || (bars(b) - bars(a)) || a.ssid.localeCompare(b.ssid));
                root.networks = nets;
            }
        }
        onExited: {
            root.scanning = !rescan;
            rescan = !rescan;
            running = rescan;
        }
    }

    Process {
        id: actionProc
        onExited: root.refresh()
    }

    Process {
        id: connectProc
        property string password: ""
        property int questions: 0       // how often nmcli asked for the password
        property bool isNew: false
        environment: root.untranslated
        stdinEnabled: true
        stdout: SplitParser {
            // The password was wrong if nmcli asks again. It would go on until its time is up.
            onRead: line => {
                if (line.includes("are required to access") && ++connectProc.questions > 1)
                    connectProc.running = false;
            }
        }
        stderr: StdioCollector {
            id: connectError
        }
        onStarted: {
            // nmcli suggests the old password, as if you had typed it. Ctrl+U clears the line.
            if (password)
                write(`\u0015${password}\n`);
            password = "";
        }
        onExited: code => {
            if (code !== 0) {
                root.error = questions > 1 ? "Wrong password" : root.explain(connectError.text);
                root.failed = root.connecting;
            }
            if (questions > 1 && isNew)
                root.forget(root.connecting);
            root.connecting = "";
            root.refresh();
            root.scan();
        }
    }
}

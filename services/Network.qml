pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import QtQuick
import qs.config

/**
 * Wi-Fi and cable. Quickshell talks to NetworkManager directly, so this costs nothing while
 * nothing changes. nmcli only runs for a moment, for things that Quickshell does not know:
 * hidden and company networks, addresses, name servers.
 */
Singleton {
    id: root

    readonly property var devices: Networking.devices.values
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property bool ethernet: devices.some(d => d.type === DeviceType.Wired && d.connected)
    readonly property var current: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property string ssid: current?.name ?? ""
    readonly property int strength: Math.round((current?.signalStrength ?? 0) * 100)
    // Something that Quickshell does not list, such as a mobile modem
    readonly property bool other: !ethernet && !ssid && Networking.connectivity === NetworkConnectivity.Full
    readonly property bool connected: ethernet || ssid !== "" || other

    readonly property bool scanning: wifi?.scannerEnabled ?? false
    readonly property var networks: {     // { ssid, signal, secure, enterprise, saved, active }
        const list = (wifi?.networks.values ?? []).filter(n => n.name).map(n => ({
            ssid: n.name, active: n.connected, saved: n.known, signal: Math.round(n.signalStrength * 100),
            secure: n.security !== WifiSecurityType.Open && n.security !== WifiSecurityType.Owe,
            enterprise: [WifiSecurityType.WpaEap, WifiSecurityType.Wpa2Eap, WifiSecurityType.Wpa3SuiteB192].includes(n.security)
        }));
        // Signals change all the time. By bars and name, the list stays calm.
        const bars = n => Math.floor(n.signal / 20);
        return list.sort((a, b) => (b.active - a.active) || (b.saved - a.saved) || (bars(b) - bars(a)) || a.ssid.localeCompare(b.ssid));
    }

    property string connecting: ""    // network that is being connected to
    property string failed: ""        // network that the last attempt failed for...
    property string error: ""         // ...and why

    function handle(name: string): var {
        return wifi?.networks.values.find(n => n.name === name) ?? null;
    }

    function toggleWifi(): void {
        Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    /** Looks for networks nearby, as long as someone wants to see them. */
    function look(on: bool): void {
        lookers = Math.max(0, lookers + (on ? 1 : -1));
        if (wifi)
            wifi.scannerEnabled = lookers > 0;
    }
    property int lookers: 0
    onWifiChanged: {
        if (wifi && lookers > 0)
            wifi.scannerEnabled = true;
    }

    function connect(name: string, password: string): void {
        if (connecting || name === ssid)
            return;
        failed = error = "";
        connecting = name;
        const net = handle(name);
        if (net) {
            attempt(net, password);
        } else {
            // From a QR code, perhaps. Look for it first
            searching.password = password;
            searching.start();
            look(true);
        }
    }

    function attempt(net, password: string): void {
        watcher.isNew = !net.known;
        watcher.started = false;
        watcher.target = net;
        if (password)
            net.connectWithPsk(password);
        else
            net.connect();
    }

    function finish(why: string): void {
        const name = connecting;
        const net = watcher.target;
        watcher.target = null;
        connecting = "";
        if (!why)
            return;
        // NetworkManager saves a new network at once, wrong password included
        if (net && watcher.isNew)
            net.forget();
        error = why;
        failed = name;
    }

    function disconnect(): void {
        current?.disconnect();
    }

    Connections {
        id: watcher

        property bool isNew: false
        property bool started: false

        target: null

        function onConnectionFailed(reason): void {
            root.finish(reason === ConnectionFailReason.NoSecrets ? "Wrong password"
                : reason === ConnectionFailReason.WifiAuthTimeout ? "Wrong password, or no answer"
                : reason === ConnectionFailReason.WifiNetworkLost ? "Out of range" : "Could not connect");
        }
        function onStateChanged(): void {
            const state = target.state;
            if (state === ConnectionState.Connecting)
                started = true;
            else if (state === ConnectionState.Connected)
                root.finish("");
            else if (state === ConnectionState.Disconnected && started)
                givenUp.restart();
        }
    }

    Timer {
        // It stopped, and nobody said why
        id: givenUp
        interval: 500
        onTriggered: {
            if (root.connecting && watcher.target?.state === ConnectionState.Disconnected)
                root.finish("Could not connect");
        }
    }

    Timer {
        // Quickshell always reports how it went. If it ever does not, do not wait forever
        interval: 70000
        running: watcher.target !== null
        onTriggered: root.finish("No answer from the network")
    }

    Timer {
        id: searching
        property string password: ""
        property int tries: 0
        interval: 1000
        repeat: true
        onRunningChanged: tries = 0
        onTriggered: {
            const net = root.handle(root.connecting);
            if (!net && ++tries < 15)
                return;
            stop();
            root.look(false);
            if (net) {
                root.attempt(net, password);
            } else {
                root.finish("Out of range");
                Quickshell.execDetached(["notify-send", "--app-name=Wi-Fi", "--icon=network-wireless", "--", `Could not find ${root.failed}`]);
            }
            password = "";
        }
    }

    // ----- a network that wants you to log in on a web page -----

    readonly property bool portal: Networking.connectivity === NetworkConnectivity.Portal
    onPortalChanged: {
        if (portal && Config.network.portal)
            login.running = true;
    }

    /** Any page without encryption leads to the login page. This one is what Arch uses to check. */
    function openPortal(): void {
        Apps.openWith("http://ping.archlinux.org/");
    }

    Process {
        id: login
        command: ["notify-send", "--app-name=Wi-Fi", "--icon=network-wireless", "--action=default=Open", "--action=open=Open its page", "--",
            `${root.ssid || "This network"} wants you to log in`, "There is no internet before that"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim())
                    root.openPortal();
            }
        }
    }

    // ----- everything off, for the plane -----

    property bool airplane: false
    property bool hadBluetooth: false

    function toggleAirplane(): void {
        airplane = !airplane;
        if (airplane)
            hadBluetooth = BluetoothSvc.powered;
        Networking.wifiEnabled = !airplane;
        if (BluetoothSvc.adapter)
            BluetoothSvc.adapter.enabled = !airplane && hadBluetooth;
        Quickshell.execDetached(["nmcli", "radio", "wwan", airplane ? "off" : "on"]);
    }

    onWifiEnabledChanged: {
        if (wifiEnabled)
            airplane = false;
    }

    // ----- what only nmcli knows -----

    // It translates its output ("yes" is "ja" in German), so ask for the original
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

    property var details: ({})        // { address, address6, gateway, dns, ownDns, mac, id } of the connection in use
    property var saved: []      // { id, name, auto, first: you prefer it }, the last used one first

    /** Reads the details and the saved networks. Pages call it when they show them. */
    function inspect(): void {
        inspector.running = true;
    }

    /** Name servers for the connection in use, with spaces between them. "" = those of the network. */
    function setDns(servers: string): void {
        if (!details.id)
            return;
        const all = servers.trim().split(/[\s,]+/).filter(s => /^[0-9a-f.:]+$/i.test(s));
        const four = all.filter(s => !s.includes(":")).join(" "), six = all.filter(s => s.includes(":")).join(" ");
        change.command = ["sh", "-c", `nmcli connection modify uuid "$1" ipv4.dns "$2" ipv6.dns "$3" ipv4.ignore-auto-dns "$4" ipv6.ignore-auto-dns "$4" &&
            nmcli connection up uuid "$1"`, "sh", details.id, four, six, all.length ? "yes" : "no"];
        change.running = true;
    }

    function setAuto(profile, on: bool): void {
        change.command = ["nmcli", "connection", "modify", "uuid", profile.id, "connection.autoconnect", on ? "yes" : "no"];
        change.running = true;
    }

    /** Of several known networks, NetworkManager takes the one with the highest number. */
    function prefer(profile, on: bool): void {
        change.command = ["nmcli", "connection", "modify", "uuid", profile.id, "connection.autoconnect-priority", on ? "10" : "0"];
        change.running = true;
    }

    // ----- networks that cost money, such as the hotspot of a phone -----

    /** Marks a network. Other programs ask NetworkManager for this, too. Counts from now on if it is in use. */
    function setLimited(profile, on: bool): void {
        change.command = ["sh", "-c", `nmcli connection modify uuid "$1" connection.metered "$2" || exit
            device=$(nmcli -g GENERAL.DEVICES connection show uuid "$1")
            [ -z "$device" ] || nmcli device modify "$device" connection.metered "$2"`, "sh", profile.id, on ? "yes" : "unknown"];
        change.running = true;
    }

    /** This network sees another hardware address than all the others, so nobody can follow the laptop around. */
    function setPrivate(profile, on: bool): void {
        change.command = ["nmcli", "connection", "modify", "uuid", profile.id, "802-11-wireless.cloned-mac-address", on ? "stable" : ""];
        change.running = true;
    }

    /** done({ limited, secret }): what is set for a saved network. */
    function ask(profile, done): void {
        asked.done = done;
        asked.command = ["nmcli", "-g", "connection.metered,802-11-wireless.cloned-mac-address", "connection", "show", "uuid", profile.id];
        asked.running = true;
    }

    /** Runs job(), unless this network is limited. For downloads that nobody waits for. */
    function unlessLimited(job): void {
        limitLooker.createObject(root, { job });
    }

    Component {
        id: limitLooker

        Process {
            property var job
            running: true
            command: ["busctl", "get-property", "org.freedesktop.NetworkManager", "/org/freedesktop/NetworkManager", "org.freedesktop.NetworkManager", "Metered"]
            stdout: StdioCollector { id: answer }
            onExited: {
                // 1 = yes, 3 = most likely, such as a phone that shares its internet
                if (!/^u [13]$/m.test(answer.text))
                    job();
                destroy();
            }
        }
    }

    Process {
        id: asked
        property var done: null
        environment: root.untranslated
        stdout: StdioCollector {
            onStreamFinished: {
                const [metered, address] = text.split("\n");
                asked.done({ limited: metered.startsWith("yes"), secret: /^(stable|random)/.test(address) });
            }
        }
    }

    function remove(profile): void {
        change.command = ["nmcli", "connection", "delete", "uuid", profile.id];
        change.running = true;
    }

    /** done(password) gets the password of a saved network, "" if it has none. */
    function secret(id: string, done): void {
        secretReader.done = done;
        secretReader.command = ["nmcli", "-e", "no", "--show-secrets", "-g", "802-11-wireless-security.psk", "connection", "show", "uuid", id];
        secretReader.running = true;
    }

    /** A network that does not send its name. */
    function connectHidden(name: string, password: string): void {
        if (connecting)
            return;
        connecting = name;
        failed = error = "";
        asker.answers = password ? [password] : [];
        asker.tries = 3;
        asker.leftover = "";
        asker.command = ["nmcli", ...(password ? ["--ask"] : []), "--wait", "40", "device", "wifi", "connect", name, "hidden", "yes"];
        asker.running = true;
    }

    /** A company or university. 'server' is the name in its certificate, to be sure that it is really them. */
    function connectCompany(name: string, user: string, password: string, server: string): void {
        if (connecting)
            return;
        connecting = name;
        failed = error = "";
        asker.answers = [user, password];
        asker.tries = 1;
        asker.command = ["sh", "-c", `
            nmcli connection delete id "$1" >/dev/null 2>&1
            nmcli connection add type wifi con-name "$1" ssid "$1" wifi-sec.key-mgmt wpa-eap 802-1x.eap peap 802-1x.phase2-auth mschapv2 \\
                802-1x.identity "$2" \${3:+802-1x.system-ca-certs yes 802-1x.domain-suffix-match "$3"} >/dev/null &&
            exec nmcli --ask --wait 40 connection up id "$1"`, "sh", name, user, server];
        asker.leftover = name;
        asker.running = true;
    }

    Process {
        id: inspector
        environment: root.untranslated
        command: ["sh", "-c", `
            nmcli -t -f UUID,TYPE,TIMESTAMP,AUTOCONNECT,NAME,AUTOCONNECT-PRIORITY connection show; echo ---
            id=$(nmcli -t -f UUID,TYPE,DEVICE connection show --active | grep -E ':(802-3-ethernet|802-11-wireless|gsm):' | head -1)
            [ -n "$id" ] || exit 0
            echo "$id"; echo ---
            nmcli -e no -t -f GENERAL.HWADDR,IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,IP6.ADDRESS,IP6.DNS device show "\${id##*:}" | sed 's/:/\\t/' | sed 's/:/\\\\:/g; s/\\t/:/'; echo ---
            nmcli -e no -t -f ipv4.dns,ipv6.dns connection show uuid "\${id%%:*}" | sed 's/:/\\t/' | sed 's/:/\\\\:/g; s/\\t/:/'`]
        stdout: StdioCollector {
            onStreamFinished: {
                const [profiles, active, facts, own] = root.sections(text);
                root.saved = profiles.filter(f => f[1] === "802-11-wireless" && f[4] !== Hotspot.profile)
                    .sort((a, b) => parseInt(b[2]) - parseInt(a[2])).map(f => ({ id: f[0], name: f[4], auto: f[3] === "yes", first: parseInt(f[5]) > 0 }));
                const all = key => facts.filter(f => f[0].startsWith(key)).map(f => f[1]).filter(v => v && v !== "--");
                root.details = {
                    id: active[0]?.[0] ?? "", mac: all("GENERAL.HWADDR")[0] ?? "", address: all("IP4.ADDRESS").join(", "), gateway: all("IP4.GATEWAY")[0] ?? "",
                    address6: all("IP6.ADDRESS").filter(a => !a.startsWith("fe80"))[0] ?? "", dns: [...all("IP4.DNS"), ...all("IP6.DNS")].join(", "),
                    ownDns: own.map(f => f[1]).filter(v => v && v !== "--").join(" ").replace(/,\s*/g, " ")
                };
            }
        }
    }

    Process {
        id: change
        environment: root.untranslated
        onExited: root.inspect()
    }

    Process {
        id: secretReader
        property var done: null
        environment: root.untranslated
        stdout: StdioCollector {
            onStreamFinished: secretReader.done(text.replace(/\n$/, ""))
        }
    }

    Timer {
        id: later
        interval: 4000
        onTriggered: asker.running = true
    }

    Process {
        // Passwords go through stdin (nmcli --ask), never argv: any user can read argv
        id: asker
        property list<string> answers: []   // to what nmcli asks: the password, and for a company the name before it
        property int questions: 0       // how often it asked
        property int tries: 1
        property string leftover: ""        // what to remove if it did not work
        environment: root.untranslated
        stdinEnabled: true
        stdout: SplitParser {
            // They were wrong if nmcli asks again. It would go on until its time is up.
            onRead: line => {
                if (/are required to access|required to connect/.test(line) && ++asker.questions > asker.answers.length)
                    asker.running = false;
            }
        }
        stderr: StdioCollector { id: problem }
        onStarted: {
            questions = 0;
            // nmcli suggests the old answer, as if you had typed it. Ctrl+U clears the line.
            if (answers.length)
                write(answers.map(a => `\u0015${a}\n`).join(""));
        }
        onExited: code => {
            const text = problem.text;
            // Right after another search, NetworkManager does not look for a hidden network
            if (code !== 0 && /no network with ssid/i.test(text) && --tries > 0) {
                later.start();
                return;
            }
            const asked = answers.length;
            answers = [];
            if (code !== 0 && leftover)
                Quickshell.execDetached(["nmcli", "connection", "delete", "id", leftover]);
            root.finish(code === 0 ? "" : questions > asked || /secrets were required|password|psk|key-mgmt/i.test(text) ? "Wrong password"
                : /no network with ssid/i.test(text) ? "Out of range"
                : /time[d-]* ?out/i.test(text) ? "No answer from the network"
                : text.trim().split("\n").pop().replace(/^Error: /, "") || "Could not connect");
        }
    }
}

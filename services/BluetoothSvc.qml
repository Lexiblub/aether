pragma Singleton
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    // The first one, if there is also one in a USB socket
    readonly property var adapter: [...Bluetooth.adapters.values].sort((a, b) => a.adapterId.localeCompare(b.adapterId))[0] ?? null
    readonly property bool available: adapter !== null
    readonly property bool powered: adapter?.enabled ?? false
    readonly property list<var> devices: Bluetooth.devices?.values ?? []
    readonly property list<var> paired: devices.filter(d => d.paired || d.trusted)
    readonly property int connectedCount: devices.filter(d => d.connected).length

    // Nearby and new. Those without a name are beacons and the like
    readonly property list<var> found: devices.filter(d => d.adapter === adapter && !d.paired && !d.trusted && d.deviceName)
    readonly property bool searching: adapter?.discovering ?? false

    function togglePower(): void {
        if (adapter)
            adapter.enabled = !adapter.enabled;
    }

    function toggleDevice(device): void {
        if (!device)
            return;
        if (device.connected)
            device.disconnect();
        else
            device.connect();
    }

    // Searching costs energy and slows down the connected ones
    function search(on: bool): void {
        if (adapter && powered && adapter.discovering !== on)
            adapter.discovering = on;
    }

    /** Lets others find this laptop for a while, to pair from a phone for example. */
    function show(on: bool): void {
        if (!adapter)
            return;
        known = devices.filter(d => d.paired).map(d => d.address);
        adapter.discoverable = on;
        adapter.pairable = on;
        listening = on;
    }

    // One that paired from its side, such as a phone, may also come back by itself
    property list<string> known: []
    readonly property list<var> newcomers: listening ? devices.filter(d => d.paired && !d.trusted && !known.includes(d.address)) : []
    onNewcomersChanged: {
        for (const device of newcomers.filter(d => d !== pairing)) {
            question = null;
            device.trusted = true;
        }
    }

    // ----- pairing -----

    property var pairing: null          // the device
    property string failed: ""          // why the last one did not work
    property bool listening: false      // visible to others

    // What the other device wants to know: { kind: "confirm" | "enter" | "show" | "allow", code }
    property var question: null

    function pair(device): void {
        failed = "";
        question = null;
        asked = "";
        pairing = device;
        const start = () => agent.write(`pair ${device.address}\n`);
        if (agent.running)
            start();
        else
            agent.first = start;
    }

    function answer(text: string): void {
        question = null;
        answered = Date.now();
        agent.write(`${text}\n`);
    }

    function cancel(): void {
        if (question)
            answer(question.kind === "confirm" || question.kind === "allow" ? "no" : "");
        pairing?.cancelPair();
        pairing = null;
        question = null;
    }

    Process {
        // Only bluetoothctl can answer the questions that come up while two devices pair.
        // It runs as long as there may be some.
        id: agent

        property var first: null

        running: root.pairing !== null || root.listening
        command: ["bluetoothctl", "--agent", "KeyboardDisplay"]
        environment: ({ LC_ALL: "C.UTF-8", TERM: "dumb" })
        stdinEnabled: true
        onStarted: {
            write("default-agent\n");
            if (first)
                first();
            first = null;
        }
        onExited: {
            root.pairing = null;
            root.question = null;
        }

        stdout: SplitParser {
            splitMarker: ""     // questions do not end with a new line
            property string rest: ""

            onRead: data => {
                rest = (rest + data).slice(-8000);
                const plain = rest.replace(/\x1b\[[0-9;?]*[A-Za-z]|[\x01\x02\r]/g, "");
                const pattern = /(Confirm passkey (\d+) \(yes\/no\):|Enter PIN code:|Enter passkey[^:\n]*:|\[agent\] (?:PIN code|Passkey): (\d+)\n|(?:Accept pairing|Authorize service \S+) \(yes\/no\):)|(Pairing successful)|Failed to pair: (\S+)\n|(Request canceled)/g;
                let hit, end = 0;
                while ((hit = pattern.exec(plain))) {
                    end = pattern.lastIndex;
                    if (hit[1])
                        root.ask(hit[1].trim(), hit[2] ? "confirm" : hit[3] ? "show" : /^Enter/.test(hit[1]) ? "enter" : "allow", hit[2] ?? hit[3] ?? "");
                    else if (hit[4])
                        root.done(true, "");
                    else if (hit[5])
                        root.done(false, hit[5]);
                    else
                        root.question = null;
                }
                rest = plain.slice(end);
            }
        }
    }

    // While a question waits, each other line of bluetoothctl writes it once more
    property string asked: ""
    property double answered: 0

    function ask(text: string, kind: string, code: string): void {
        if (text === asked && (question || Date.now() - answered < 3000))
            return;
        asked = text;
        failed = "";
        question = { kind, code };
    }

    function done(worked: bool, why: string): void {
        const device = pairing;
        pairing = null;
        question = null;
        if (!device)
            return;
        if (worked) {
            // So that it comes back by itself the next time
            device.trusted = true;
            device.connect();
        } else {
            failed = /AuthenticationFailed|AuthenticationRejected/.test(why) ? "The code was wrong, or the other device said no"
                : /AuthenticationCanceled/.test(why) ? "Canceled"
                : /AuthenticationTimeout|ConnectionAttemptFailed|NotReady|InProgress/.test(why) ? "No answer. Is it still in pairing mode?"
                : /AlreadyExists/.test(why) ? "Already paired" : `It did not work (${why.replace(/^org\.bluez\.Error\./, "")})`;
        }
    }
}

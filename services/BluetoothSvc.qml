pragma Singleton
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool powered: adapter?.enabled ?? false
    readonly property list<var> devices: Bluetooth.devices?.values ?? []
    readonly property list<var> paired: devices.filter(d => d.paired || d.trusted)
    readonly property int connectedCount: devices.filter(d => d.connected).length

    // Nearby and new. Those without a name are beacons and the like
    readonly property list<var> found: devices.filter(d => !d.paired && !d.trusted && d.deviceName)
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
        adapter.discoverable = on;
        adapter.pairable = on;
        listening = on;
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
        pairing = device;
        const start = () => agent.write(`pair ${device.address}\n`);
        if (agent.running)
            start();
        else
            agent.first = start;
    }

    function answer(text: string): void {
        question = null;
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
                rest = (rest + data.replace(/\x1b\[[0-9;?]*[A-Za-z]|[\x01\x02\r]/g, "")).slice(-2000);
                const hit = rest.match(/Confirm passkey (\d+) \(yes\/no\):|(Enter PIN code|Enter passkey)[^:]*:|\[agent\] (?:PIN code|Passkey): (\S+)|(Accept pairing|Authorize service \S+) \(yes\/no\):|(Pairing successful)|Failed to pair: (\S+)|(Request canceled)/);
                if (!hit)
                    return;
                rest = rest.slice(hit.index + hit[0].length);
                if (hit[1])
                    root.question = { kind: "confirm", code: hit[1] };
                else if (hit[2])
                    root.question = { kind: "enter", code: "" };
                else if (hit[3])
                    root.question = { kind: "show", code: hit[3] };
                else if (hit[4])
                    root.question = { kind: "allow", code: "" };
                else if (hit[5])
                    root.done(true, "");
                else if (hit[6])
                    root.done(false, hit[6]);
                else
                    root.question = null;
            }
        }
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

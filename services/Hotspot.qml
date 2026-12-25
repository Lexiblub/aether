pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import "../utils/Qr.js" as Qr

/**
 * Shares the internet of this laptop over Wi-Fi. The card can only do one thing at a time, so
 * the internet itself has to come from a cable or a phone.
 */
Singleton {
    id: root

    readonly property string profile: "aether-hotspot"
    readonly property bool possible: Network.wifi !== null
    property bool on: false
    property bool busy: false
    property string name: ""
    property string password: ""
    property string error: ""

    readonly property string code: on && password ? Qr.wifiText(name, password, "WPA") : ""

    Component.onCompleted: refresh()

    function refresh(): void {
        looker.running = true;
    }

    function toggle(): void {
        if (busy)
            return;
        busy = true;
        error = "";
        // Without a password nmcli makes a good one up. That way it is never in argv,
        // which any user can read
        switcher.command = on ? ["nmcli", "connection", "down", "id", profile]
            : ["sh", "-c", `
                if nmcli -t -f NAME connection show | grep -qxF "$1"; then
                    nmcli connection modify id "$1" 802-11-wireless.ssid "$3" && nmcli --wait 20 connection up id "$1"
                else
                    nmcli --wait 20 device wifi hotspot ifname "$2" con-name "$1" ssid "$3" &&
                        nmcli connection modify id "$1" connection.autoconnect no
                fi`, "sh", profile, Network.wifi.name, wantedName];
        switcher.running = true;
    }
    readonly property string wantedName: Config.network.hotspotName || host.text().trim() || "Aether"

    /** At least eight characters, that is a rule of WPA. */
    function setPassword(text: string): void {
        if (text.length < 8 || text.length > 63 || text === password)
            return;
        writer.text = text;
        writer.running = true;
    }

    FileView {
        id: host
        path: "/etc/hostname"
        blockLoading: true
        printErrors: false
    }

    Process {
        id: switcher
        environment: Network.untranslated
        stderr: StdioCollector { id: problem }
        onExited: code => {
            root.busy = false;
            if (code !== 0)
                root.error = /dnsmasq|IP configuration/i.test(problem.text) ? "Install dnsmasq, the hotspot needs it"
                    : problem.text.trim().split("\n").pop().replace(/^Error: /, "").slice(0, 200) || "It did not work";
            root.refresh();
        }
    }

    Process {
        id: writer
        property string text: ""
        environment: Network.untranslated
        command: ["nmcli", "connection", "edit", "id", root.profile]
        stdinEnabled: true
        stdout: StdioCollector {}
        onStarted: {
            write(`set 802-11-wireless-security.psk ${text}\nsave persistent\nquit\n`);
            text = "";
        }
        onExited: {
            // The others have to log in again
            if (root.on)
                switcher.exec(["nmcli", "--wait", "20", "connection", "up", "id", root.profile]);
            else
                root.refresh();
        }
    }

    Process {
        id: looker
        environment: Network.untranslated
        command: ["sh", "-c", `
            nmcli -t -f NAME,ACTIVE connection show | grep "^$1:"; echo ---
            nmcli -t --show-secrets -g 802-11-wireless.ssid,802-11-wireless-security.psk connection show id "$1" 2>/dev/null; true`, "sh", root.profile]
        stdout: StdioCollector {
            onStreamFinished: {
                const [state, values] = Network.sections(text);
                root.on = state[0]?.[1] === "yes";
                root.name = values[0]?.[0] ?? "";
                root.password = values[1]?.[0] ?? "";
            }
        }
    }
}

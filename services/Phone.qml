pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

/** Phones and tablets that run KDE Connect. Looks only while a list shows them. */
Singleton {
    id: root

    property bool installed: false
    property list<var> list: []         // { id, name, paired, here, battery: percent or -1, charging }
    property bool busy: false

    Component.onCompleted: refresh()

    function refresh(): void {
        finder.running = true;
    }

    function run(device, ...args): void {
        Quickshell.execDetached(["kdeconnect-cli", "--device", device.id, ...args]);
    }

    /** What you copied goes to the clipboard of the phone. */
    function sendClipboard(device): void {
        run(device, "--send-clipboard");
        Indicator.say("content_paste_go", `Copied to ${device.name}`);
    }

    function sendFile(device, file: string): void {
        run(device, "--share", file);
        Indicator.say("upload_file", `Sent to ${device.name}`);
    }

    function ring(device): void {
        run(device, "--ring");
    }

    function browse(device): void {
        Quickshell.execDetached(["sh", "-c", `kdeconnect-cli --device "$1" --mount && xdg-open "$(kdeconnect-cli --device "$1" --get-mount-point)"`, "sh", device.id]);
    }

    function pair(device): void {
        run(device, device.paired ? "--unpair" : "--pair");
        later.restart();
    }

    Timer {
        id: later
        interval: 3000
        onTriggered: root.refresh()
    }

    Process {
        id: finder
        command: ["sh", "-c", `
            command -v kdeconnect-cli >/dev/null || exit
            echo installed
            kdeconnect-cli --refresh >/dev/null 2>&1
            here="$(kdeconnect-cli --list-available --id-only 2>/dev/null)"
            kdeconnect-cli --list-devices --id-name-only 2>/dev/null | while read -r id name; do
                d="/modules/kdeconnect/devices/$id"
                ask() { busctl --user --json=short get-property org.kde.kdeconnect "$1" "$2" "$3" 2>/dev/null | sed 's/.*"data":\\(.*\\)}/\\1/'; }
                printf '%s\\t%s\\t%s\\t%s\\t%s\\t%s\\n' "$id" "$name" "$(ask "$d" org.kde.kdeconnect.device isPaired)" \\
                    "$(printf '%s\\n' "$here" | grep -qxF "$id" && echo true)" \\
                    "$(ask "$d/battery" org.kde.kdeconnect.device.battery charge)" "$(ask "$d/battery" org.kde.kdeconnect.device.battery isCharging)"
            done`]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                root.installed = lines[0] === "installed";
                root.list = lines.slice(1).filter(l => l).map(l => l.split("\t")).map(f => ({
                    id: f[0], name: f[1], paired: f[2] === "true", here: f[3] === "true", battery: f[4] === "" ? -1 : parseInt(f[4]), charging: f[5] === "true"
                })).sort((a, b) => b.here - a.here || b.paired - a.paired);
            }
        }
    }
}

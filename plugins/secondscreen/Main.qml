import Quickshell
import Quickshell.Io
import QtQuick
import qs.services

/** Runs second-screen.sh while another device is a screen, and shows how to connect. */
Scope {
    id: root

    readonly property bool on: server.running
    property bool extra: true           // a new screen, or what one of this laptop shows
    property string address: ""         // with the port. "" until the other one may connect
    property string password: ""
    property string problem: ""
    // The apps AVNC and bVNC take all of it from the QR code
    readonly property string link: `vnc://${address}/?VncUsername=aether&VncPassword=${password}&ConnectionName=Aether`

    function start(more: bool): void {
        server.running = false;
        address = password = problem = "";
        root.extra = more;
        const how = Plugins.option("secondscreen", "touch", true) ? "touch" : "look";
        const place = `${Plugins.option("secondscreen", "scale", 1)}`;
        server.command = [Plugins.path("secondscreen", "second-screen.sh"), ...(more
            ? ["extend", Plugins.option("secondscreen", "size", "1280x800"), place, Plugins.option("secondscreen", "side", "auto-right")] : ["show", Windows.screen?.name ?? ""]), how];
        server.running = true;
        Visibilities.open("secondscreen", "");
    }

    function stop(): void {
        server.running = false;
        Visibilities.close("secondscreen");
    }

    Process {
        id: server
        stdout: SplitParser {
            onRead: line => {
                const [kind, address, port, password] = line.split(" ");
                if (kind !== "ready")
                    return;
                root.password = password;
                root.address = `${address}:${port}`;
            }
        }
        onExited: code => {
            root.address = "";
            if (code !== 0 && code !== 15 && code !== 143)
                root.problem = ({ 30: "There is no network", 31: "Hyprland made no new screen", 127: "wayvnc is not installed" })[code] ?? "It did not start";
        }
    }

    readonly property var actions: [
        { id: "secondScreen", name: "Use a tablet as a second screen", desc: "Or a phone, or another laptop, in the same Wi-Fi", symbol: "tablet_android", words: "monitor extend vnc wireless display ipad", run: () => on ? stop() : start(true) },
        { id: "showScreen", name: "Show this screen on a tablet", desc: "And control the laptop from there", symbol: "screen_share", words: "vnc remote mirror cast present phone", run: () => on ? stop() : start(false) }
    ]
    readonly property var tiles: [
        { id: "secondscreen", name: "Tablet screen", icon: () => "tablet_android", sub: () => on ? address ? "Ready" : "One moment…" : "Off", on: () => on, run: () => on ? Visibilities.open("secondscreen", "") : start(true) }
    ]

    LazyLoader {
        active: Visibilities.current === "secondscreen"
        ScreenPanel {
            main: root
        }
    }
}

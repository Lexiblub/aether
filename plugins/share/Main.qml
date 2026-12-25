import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.utils
import qs.widgets

/** Runs share.py while something is shared, and shows its address as a QR code. */
Scope {
    id: root

    property string address: ""
    property string what: ""            // the name of the file, "" = files from the phone
    property var log: []                // what went over
    property string problem: ""
    readonly property string folder: Quickshell.env("XDG_DOWNLOAD_DIR") || `${Paths.home}/Downloads`

    function start(how: string, path: string): void {
        server.running = false;
        address = problem = "";
        log = [];
        what = how === "send" ? path.split("/").pop() : "";
        server.command = ["python3", "-I", Plugins.path("share", "share.py"), how, path];
        server.running = true;
        Visibilities.open("share", "");
    }

    function stop(): void {
        server.running = false;
        Visibilities.close("share");
    }

    Process {
        id: server
        stdout: SplitParser {
            onRead: line => {
                const [kind, text] = line.split("\t");
                if (kind === "address")
                    root.address = text;
                else if (kind === "problem")
                    root.problem = text;
                else
                    root.log = [...root.log, kind === "sent" ? "The phone has it" : `Got ${text.split("/").pop()}`];
            }
        }
        onExited: code => {
            root.address = "";
            if (code === 127)
                root.problem = "python is not installed";
        }
    }

    FilePicker {
        id: picker
    }

    readonly property list<var> actions: [
        { id: "shareSend", name: "Send a file to a phone", desc: "With a QR code, in the same Wi-Fi", symbol: "qr_code_2", words: "share airdrop", run: arg => arg ? start("send", arg) : picker.choose("Send a file to a phone", [], path => start("send", path)) },
        { id: "shareGet", name: "Get files from a phone", desc: "With a QR code, in the same Wi-Fi", symbol: "qr_code_2", words: "share airdrop receive upload", run: () => start("get", folder) }
    ]
    readonly property list<var> tiles: [
        { id: "share", name: "Share", icon: () => "qr_code_2", sub: () => address ? what || "Files from a phone" : "Off", on: () => address !== "", run: () => address ? Visibilities.open("share", "") : start("get", folder) }
    ]

    function forFile(path: string): var {
        return path.endsWith("/") ? [] : [{ name: "Send it to a phone", desc: "With a QR code", symbol: "qr_code_2", later: true, run: () => start("send", path) }];
    }

    LazyLoader {
        active: Visibilities.current === "share"
        SharePanel {
            main: root
        }
    }
}

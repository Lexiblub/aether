import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.utils

/** Starts scrcpy, which does the work. See phone.sh. */
Scope {
    id: root

    property string running: ""         // what works: screen or camera
    property string waits: ""
    readonly property bool camera: running === "camera"

    function start(what: string): void {
        if (worker.running) {
            worker.running = false;
            return;
        }
        const o = (key, otherwise) => Plugins.option("phonescreen", key, otherwise);
        const size = o("size", 1600);
        worker.what = what;
        worker.command = [Plugins.path("phonescreen", "phone.sh"), what, o("wireless", false) ? `${Paths.state}/phone` : "", ...(what === "camera" ? [o("facing", "back")]
            : ["--stay-awake", "--window-title=Phone", ...(size ? [`--max-size=${size}`] : []), ...(o("dark", false) ? ["--turn-screen-off"] : []), ...(o("sound", true) ? [] : ["--no-audio"])])];
        worker.running = true;
    }

    function say(title: string, text: string): void {
        Quickshell.execDetached(["notify-send", "--app-name=Phone", "--icon=phone", "--", title, text]);
    }

    Process {
        id: worker
        property string what
        stdout: SplitParser {
            onRead: line => {
                if (line === "ask")
                    root.say("Look at the phone", "It asks whether this laptop may use it.");
                else if (line === "password")
                    Auth.explain("Aether adds a webcam that shows the picture of the phone.");
                root.running = line === "on" ? worker.what : "";
                root.waits = line === "on" ? "" : line;
                if (root.camera)
                    root.say("The phone is a webcam now", "In other programs it is called Phone.");
            }
        }
        stderr: StdioCollector {
            id: problem
        }
        onExited: (code, status) => {
            root.running = root.waits = "";
            if (code === 127)
                Extras.missingFor("phonescreen") ? Extras.install("scrcpy") : root.say("scrcpy is not installed", "This needs it.");
            else if (code === 30)
                root.say("No phone is connected", "In its settings, open About phone and tap the build number seven times. Then switch on USB debugging under Developer options, and connect the cable.");
            else if (code === 31)
                root.say("The phone did not allow it", "Connect it again, and allow it there.");
            else if (code === 32)
                root.say("No webcam for the phone", "This needs v4l2loopback-dkms, and linux-headers.");
            else if (code === 1)
                root.say("The phone does not work", problem.text.trim().replace(/^ERROR: /, "") || "Connect it again.");
        }
    }

    readonly property var actions: [
        { id: "phoneScreen", name: "Phone in a window", desc: "Use an Android phone with the mouse and the keyboard", symbol: "mobile_screen_share", words: "android scrcpy mirror screen", run: () => start("screen") },
        { id: "phoneCamera", name: "Phone as a webcam", desc: "With the camera of an Android phone", symbol: "video_camera_front", words: "android scrcpy droidcam video call", run: () => start("camera") }
    ]
    readonly property var tiles: [
        { id: "phoneScreen", name: "Phone in a window", icon: () => camera ? "video_camera_front" : "mobile_screen_share", sub: () => camera ? "It is a webcam" : running ? "On" : waits === "ask" ? "Look at the phone" : worker.running ? "One moment…" : "Off", on: () => worker.running, run: () => start("screen") }
    ]
}

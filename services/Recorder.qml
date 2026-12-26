pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/** The screen recording that is running, if there is one. scripts/record.sh does the work. */
Singleton {
    id: root

    property bool active: false
    property real since: 0
    property int seconds: 0
    property int countdown: 0
    readonly property string time: `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, "0")}`

    // The part that is being recorded, "X,Y WxH", or "" for a whole screen
    property string region: ""

    /** Without a region: the whole screen. Waits for the seconds in Capture.delay. */
    function start(part: string, screen: string): void {
        if (active || countdown > 0)
            return;
        region = part;
        starter.screen = screen || Windows.screen?.name || "";
        countdown = Capture.delay;
        Capture.delay = 0;
        if (countdown > 0) {
            Indicator.say("videocam", `${countdown}`);
            counting.start();
        } else {
            begin();
        }
    }

    function toggle(): void {
        if (countdown > 0)
            countdown = 0;
        else
            active ? stop() : start("", "");
    }

    function stop(): void {
        Quickshell.execDetached([`${Paths.scripts}/record.sh`, "stop"]);
    }

    function begin(): void {
        const c = Config.capture;
        Quickshell.execDetached([`${Paths.scripts}/record.sh`, "start", "--screen", starter.screen, "--frames", `${c.frames}`, "--folder", Paths.expandHome(c.videos),
            ...(region ? ["--region", region] : []), ...(c.sound ? ["--sound"] : []), ...(c.microphone ? ["--mic"] : []), ...(c.gif ? ["--gif"] : [])]);
    }

    Timer {
        id: counting
        interval: 1000
        repeat: true
        onTriggered: {
            if (root.countdown > 0)
                root.countdown--;
            else
                return stop();      // it was called off
            if (root.countdown > 0)
                return Indicator.say("videocam", `${root.countdown}`);
            stop();
            Indicator.visible = false;
            starter.start();
        }
    }

    Timer {
        // The number has to be off the screen
        id: starter
        property string screen
        interval: 150
        onTriggered: root.begin()
    }

    onActiveChanged: seconds = 0

    Timer {
        interval: 1000
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: root.seconds = Math.max(0, Math.round((Date.now() - root.since) / 1000))
    }

    FileView {
        // The script writes when it started, and empties the file at the end
        path: `${Paths.runtime}/aether-recording`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            root.since = parseFloat(text()) * 1000 || 0;
            root.active = root.since > 0;
        }
    }

    // ----- the last minute, again: only with gpu-screen-recorder -----

    readonly property bool replaying: replay.running

    /** Saves the last seconds as a video. */
    function saveReplay(): void {
        if (!replay.running)
            return Indicator.say("replay", "Turn on instant replay in the settings first");
        replay.signal(10);      // SIGUSR1
        Indicator.say("replay", `The last ${Config.capture.replay} s are saved`);
    }

    Process {
        id: replay
        running: Config.capture.replay > 0 && !Visibilities.locked
        command: ["sh", "-c", 'command -v gpu-screen-recorder >/dev/null || exit 0; mkdir -p "$1"; umask 077; exec gpu-screen-recorder -w "$2" -f "$3" -r "$4" -c mp4 -a default_output -o "$1"', "sh",
            Paths.expandHome(Config.capture.videos), Windows.screen?.name ?? "", `${Config.capture.frames}`, `${Config.capture.replay}`]
    }
}

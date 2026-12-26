pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/**
 * Which packages have updates, and whether Arch has news that you should read before you
 * install them. Off until you turn it on in the settings: it asks the package servers.
 */
Singleton {
    id: root

    property var list: []         // { name, from, to, source: "" | "aur" | "flatpak" | "firmware" }
    readonly property int count: list.length
    property var news: []         // { title, link, date }, only what is new since the last update
    property bool restartNeeded: false  // the running kernel is gone from the disk
    property bool checking: false
    property real checkedAt: 0

    readonly property bool wanted: Config.updates.check
    onWantedChanged: wanted ? soon.restart() : (list = [], news = [])
    Component.onCompleted: {
        if (wanted)
            soon.restart();
    }

    function check(): void {
        if (!checking) {
            checking = true;
            finder.running = true;
        }
    }

    /** Updates everything, in a terminal where you can watch and type your password. */
    function install(): void {
        Apps.terminal([`${Paths.scripts}/updates.sh`, "install", ...(Config.updates.snapshot ? ["--snapshot"] : [])], false);   // asks to check again at its end
    }

    /** Back to the packages from before the last update, if one of them broke something. */
    function undo(): void {
        Apps.terminal([`${Paths.scripts}/updates.sh`, "undo"], false);
    }

    Timer {
        id: soon
        interval: 45000         // not in the first moments after login
        onTriggered: Network.unlessLimited(() => root.check())
    }

    Timer {
        interval: Math.max(1, Config.updates.every) * 3600000
        running: root.wanted
        repeat: true
        onTriggered: Network.unlessLimited(() => root.check())
    }

    Process {
        id: finder
        command: [`${Paths.scripts}/updates.sh`, "list", ...(Config.updates.news ? ["--news"] : [])]
        stdout: StdioCollector {
            onStreamFinished: {
                const packages = [], news = [];
                let restart = false;
                for (const line of text.split("\n")) {
                    const f = line.split("\t");
                    if (f[0] === "package")
                        packages.push({ source: f[1], name: f[2], from: f[3], to: f[4] });
                    else if (f[0] === "news")
                        news.push({ title: f[1], link: f[2], date: f[3] });
                    else if (f[0] === "restart")
                        restart = true;
                }
                const before = root.count;
                root.list = packages;
                root.news = news;
                root.restartNeeded = restart;
                if (Config.updates.tell && packages.length >= Config.updates.tell && before < Config.updates.tell)
                    Quickshell.execDetached(["notify-send", "--app-name=Updates", "--icon=system-software-update", `${packages.length} updates`,
                        news.length ? "Read the Arch news before you install them" : "Whenever you have a moment"]);
            }
        }
        onExited: {
            root.checking = false;
            root.checkedAt = Date.now();
        }
    }
}

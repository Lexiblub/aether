import Quickshell
import Quickshell.Io
import QtQuick
import qs.services

/** list.py finds them, linux-wallpaperengine draws them. Those that are only a video play like any other video. */
Scope {
    id: root

    property var list: []               // { id, title, kind, folder, preview, file }
    property bool known: false
    readonly property var chosen: Plugins.option("engine", "chosen", null)       // { folder, title }
    property bool broken: false
    readonly property bool rests: Visibilities.locked || Modes.game || (!Plugins.option("engine", "battery", false) && Battery.present && !Battery.pluggedIn)

    function look(): void {
        finder.running = true;
    }
    Process {
        id: finder
        command: ["python3", Plugins.path("engine", "list.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                root.list = text.split("\n").filter(l => l).map(l => JSON.parse(l)).sort((a, b) => a.title.localeCompare(b.title));
                root.known = true;
            }
        }
    }

    function use(w: var): void {
        broken = false;
        if (w.kind === "video") {
            stop();
            WallpaperSvc.setWallpaper(w.file);
            return;
        }
        // Its small picture gives the colors, and is there while it rests
        const picture = WallpaperSvc.pictures.includes(WallpaperSvc.ending(w.preview)) ? w.preview : "";
        if (picture)
            WallpaperSvc.setWallpaper(picture);
        Plugins.setOption("engine", "chosen", { folder: w.folder, title: w.title, picture });
    }
    function stop(): void {
        Plugins.setOption("engine", "chosen", undefined);
    }
    Connections {
        // You chose another wallpaper
        target: WallpaperSvc
        function onChosenChanged(): void {
            if (root.chosen?.picture && WallpaperSvc.chosen !== root.chosen.picture)
                root.stop();
        }
    }

    // Another wallpaper, another screen or another speed is another job, which starts anew
    readonly property string job: !chosen || rests || broken ? "" : JSON.stringify(["linux-wallpaperengine", "--fps", `${Plugins.option("engine", "fps", 24)}`, "--scaling", "fill", ...(Plugins.option("engine", "sound", false) ? [] : ["--silent"]),
        ...[...Quickshell.screens].reduce((all, s) => [...all, "--screen-root", s.name, "--bg", chosen.folder], [])])
    Variants {
        model: root.job ? [root.job] : []
        Process {
            required property string modelData
            running: true
            command: ["sh", "-c", 'command -v "$1" >/dev/null || exit 127; exec "$@"', "sh", ...JSON.parse(modelData)]
            onExited: code => {
                root.broken = true;
                Quickshell.execDetached(["notify-send", "--app-name=Wallpaper Engine", "--icon=preferences-desktop-wallpaper", "--", ...(code === 127 ? ["linux-wallpaperengine is not installed", "It is in the AUR: linux-wallpaperengine-git"]
                    : [`${root.chosen?.title ?? "It"} does not work`, "Not every wallpaper works on Linux. Choose another one."])]);
            }
        }
    }

    readonly property var actions: [
        { id: "engine", name: "Wallpapers of Wallpaper Engine", symbol: "animated_images", words: "steam workshop live animated background", run: () => Visibilities.toggle("engine", "") }
    ]
    LazyLoader {
        active: Visibilities.current === "engine"
        EnginePanel {
            main: root
        }
    }
}

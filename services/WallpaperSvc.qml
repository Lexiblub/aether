pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/** The picture behind the windows, or a video. One for all screens, or one for each. */
Singleton {
    id: root

    readonly property list<string> pictures: ["jpg", "jpeg", "png", "webp", "avif", "jxl", "bmp"]
    readonly property list<string> videos: ["mp4", "mkv", "webm", "mov", "gif"]

    // What the shell can draw itself, with widgets/DrawnWallpaper.qml. As a path: "aether:hills"
    readonly property var drawings: [{ id: "hills", name: "Hills" }, { id: "waves", name: "Waves" }, { id: "circles", name: "Circles" }, { id: "glow", name: "Glow" }, { id: "plain", name: "Only a color" }]

    property string chosen: ""              // what you picked
    property var own: memory.value.own ?? ({})      // { "<screen>": path } for screens with their own
    readonly property bool night: Config.wallpaper.night !== "" && Daytime.night(Config.appearance.dayNight === "times" ? "times" : "sun")

    readonly property string wanted: night ? Paths.expandHome(Config.wallpaper.night) : chosen
    // The picture to show: of a video, a still from it
    readonly property string current: pictureOf(wanted)
    property var stills: memory.value.stills ?? ({})

    onCurrentChanged: {
        if (current && Config.appearance.scheme === "dynamic")
            Schemes.generate();
    }

    function ending(path: string): string {
        return path.split(".").pop().toLowerCase();
    }

    function isVideo(path: string): bool {
        return videos.includes(ending(path));
    }

    function drawingOf(path: string): string {
        return path.startsWith("aether:") ? path.slice(7) : "";
    }

    function pictureOf(path: string): string {
        return drawingOf(path) ? "" : isVideo(path) ? stills[path] ?? "" : path;
    }

    function pictureFor(screen: string): string {
        return pictureOf(own[screen] || wanted);
    }

    /** What to draw if there is no picture. */
    function drawingFor(screen: string): string {
        return drawingOf(own[screen] || wanted) || (own[screen] || wanted ? "plain" : drawings[0].id);
    }

    /** For all screens, or only for one. */
    function set(path: string, screen: string): void {
        if (!path)
            return;
        if (screen) {
            own = Object.assign({}, own, { [screen]: path });
        } else {
            own = {};
            chosen = path;
            write(Paths.wallpaperStateFile, path);
        }
        remember();
    }

    function setWallpaper(path: string): void {
        set(path, "");
    }

    /** This screen shows the same as the others again. */
    function forget(screen: string): void {
        const rest = Object.assign({}, own);
        delete rest[screen];
        own = rest;
        remember();
    }

    function remember(): void {
        memory.save({ own, stills, daily: gotDaily });
    }

    function write(path: string, content: string): void {
        Quickshell.execDetached(["sh", "-c", 'umask 077; printf %s "$1" > "$2"', "aether", content, path]);
    }

    StateFile {
        id: memory
        name: "wallpapers"
        value: ({})
    }

    FileView {
        path: Paths.wallpaperStateFile
        printErrors: false      // there is none until you pick one
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const t = text().trim();
            if (t && t !== root.chosen)
                root.chosen = t;
        }
    }

    // ----- all the pictures there are -----

    property list<string> all: []           // the newest first
    property bool looking: false
    readonly property string folder: Paths.expandHome(Config.wallpaper.directory)

    function look(): void {
        looking = true;
        lister.running = true;
    }

    readonly property var patterns: [...pictures, ...videos].reduce((list, e) => [...list, ...(list.length ? ["-o"] : []), "-iname", `*.${e}`], [])

    Process {
        id: lister
        property var then: null
        command: ["find", "-L", root.folder, "-maxdepth", "5", "-type", "f", "-not", "-path", "*/.*", "(", ...root.patterns, ")", "-printf", "%T@\t%p\n"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.all = text.split("\n").filter(l => l).map(l => l.split("\t")).sort((a, b) => b[0] - a[0]).map(f => f[1]);
                root.looking = false;
                if (lister.then)
                    lister.then();
                lister.then = null;
            }
        }
    }

    // ----- another one -----

    function random(): void {
        another(true);
    }

    function next(): void {
        another(Config.wallpaper.random);
    }

    function another(random: bool): void {
        lister.then = () => {
            const list = random ? all.filter(p => p !== chosen) : [...all].sort((a, b) => a.localeCompare(b));
            if (list.length)
                set(random ? list[Math.floor(Math.random() * list.length)] : list[(list.indexOf(chosen) + 1) % list.length], "");
        };
        look();
    }

    Timer {
        interval: Math.max(1, Config.wallpaper.every) * 60000
        running: Config.wallpaper.every > 0 && !Visibilities.locked && !Modes.game
        repeat: true
        onTriggered: root.next()
    }

    // ----- videos: mpvpaper plays them -----

    // { "<screen>": path }, or "*" for all of them
    readonly property var films: {
        const out = {};
        if (isVideo(wanted) && !Object.keys(own).length)
            out["*"] = wanted;
        else
            for (const screen of [...Quickshell.screens])
                if (isVideo(own[screen.name] || wanted))
                    out[screen.name] = own[screen.name] || wanted;
        return out;
    }
    readonly property bool play: !Modes.game && !Visibilities.locked && (Config.wallpaper.videoOnBattery || !Battery.present || Battery.pluggedIn)
    onFilmsChanged: still.next()

    Variants {
        model: root.play ? Object.keys(root.films) : []

        Process {
            required property string modelData
            // It stops by itself while a window covers everything
            running: true
            command: ["sh", "-c", 'command -v mpvpaper >/dev/null || exit 127; exec mpvpaper --auto-pause -o "no-audio loop hwdec=auto-safe panscan=1.0" "$1" "$2"', "sh", modelData, root.films[modelData] ?? ""]
            onExited: code => {
                if (code === 127)
                    Indicator.say("movie", "Videos as a wallpaper need mpvpaper");
            }
        }
    }

    Process {
        id: still
        property string from
        function next(): void {
            const path = running ? undefined : Object.values(root.films).find(p => !root.stills[p] && p !== from);
            if (path)
                make(path);
        }
        onRunningChanged: {
            if (!running)
                next();
        }
        function make(path: string): void {
            from = path;
            command = ["sh", "-c", 'mkdir -p "$2" && f="$2/still-$(printf %s "$1" | sha1sum | cut -c1-16).jpg" && { [ -s "$f" ] || ffmpeg -v error -ss 1 -i "$1" -frames:v 1 -q:v 3 "$f" || ffmpeg -v error -i "$1" -frames:v 1 -q:v 3 "$f"; } && echo "$f"', "sh", path, Paths.cache];
            running = true;
        }
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text.trim())
                    return;
                root.stills = Object.assign({}, root.stills, { [still.from]: text.trim() });
                root.remember();
            }
        }
    }

    // ----- pictures from the web, if you allow it -----

    property list<var> found: []            // { name, small, full, size }
    property string status: ""
    property string fetching: ""            // the one that is on its way

    function searchWallhaven(words: string, page: int): void {
        if (!Config.wallpaper.online)
            return;
        status = "Looking…";
        search.source = "wallhaven";
        search.more = page > 1;
        // Only what is safe to look at anywhere (purity 100), and large enough for a laptop
        search.command = ["curl", "-sfL", "--max-time", "15", "--max-filesize", "4000000",
            `https://wallhaven.cc/api/v1/search?q=${encodeURIComponent(words)}&categories=111&purity=100&atleast=1920x1080&sorting=${words ? "relevance" : "toplist"}&page=${page}`];
        search.running = false;
        search.running = true;
    }

    function searchBing(): void {
        if (!Config.wallpaper.online && !Config.wallpaper.daily)
            return;
        status = "Looking…";
        search.source = "bing";
        search.more = false;
        search.command = ["curl", "-sfL", "--max-time", "15", "--max-filesize", "4000000", "https://www.bing.com/HPImageArchive.aspx?format=js&idx=0&n=8&mkt=en-US"];
        search.running = false;
        search.running = true;
    }

    Process {
        id: search
        property string source
        property bool more
        property var then: null
        stdout: StdioCollector {
            onStreamFinished: {
                let list = [];
                try {
                    const answer = JSON.parse(text);
                    list = search.source === "bing"
                        ? answer.images.filter(i => /^\/th\?id=[\w.%&=-]+$/.test(i.urlbase)).map(i => ({ name: `bing-${i.startdate}.jpg`, title: i.copyright, small: `https://www.bing.com${i.urlbase}_400x240.jpg`, full: `https://www.bing.com${i.urlbase}_UHD.jpg` }))
                        : answer.data.filter(i => /^https:\/\/w\.wallhaven\.cc\/full\/[\w/.-]+$/.test(i.path) && /^https:\/\/th\.wallhaven\.cc\/[\w/.-]+$/.test(i.thumbs.small))
                            .map(i => ({ name: i.path.split("/").pop(), title: i.resolution, small: i.thumbs.small, full: i.path }));
                } catch (e) {}
                root.status = list.length || search.more ? "" : text ? "Nothing found" : "No answer from the website";
                root.found = search.more ? [...root.found, ...list] : list;
                if (search.then)
                    search.then();
                search.then = null;
            }
        }
    }

    /** Saves it in your folder of pictures, and shows it. */
    function download(picture, daily = false): void {
        if (loader.running)
            return;
        fetching = picture.name;
        const folder = `${root.folder}/Aether`;
        loader.daily = daily === true;
        loader.file = `${folder}/${picture.name}`;
        loader.command = ["sh", "-c", 'mkdir -p "$2" && { [ -s "$3" ] || { curl -sfL --max-time 90 --max-filesize 80000000 -o "$3.part" "$1" && mv "$3.part" "$3"; }; }', "sh", picture.full, folder, loader.file];
        loader.running = true;
    }

    Process {
        id: loader
        property string file
        property bool daily
        onExited: code => {
            root.fetching = "";
            if (code === 0) {
                if (daily)
                    root.gotDaily = root.today;
                root.set(file, "");
            } else {
                root.status = "Could not load that picture";
            }
        }
    }

    // The picture of the day, once a day
    property string gotDaily: memory.value.daily ?? ""
    SystemClock {
        id: clock
        enabled: Config.wallpaper.daily
        precision: SystemClock.Hours
    }
    readonly property string today: Config.wallpaper.daily ? Qt.formatDate(clock.date, "yyyy-MM-dd") : ""
    onTodayChanged: {
        if (today && today !== gotDaily)
            dailySoon.start();
    }
    Timer {
        id: dailySoon
        interval: 20000         // the network may not be there yet
        onTriggered: {
            interval = 600000;
            if (root.today === "" || root.today === root.gotDaily)
                return;
            start();            // look again later, in case it does not work now
            search.then = () => {
                if (root.found.length)
                    root.download(root.found[0], true);
            };
            root.searchBing();
        }
    }
}

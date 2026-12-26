import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.utils

/** One download after the other, with yt-dlp. */
Scope {
    id: root

    property var jobs: []               // { id, address, sound, state, title, done, speed, left, file, problem }, the newest first
    readonly property var now: jobs.find(j => j.state === "runs") ?? null
    readonly property int waiting: jobs.filter(j => j.state === "waits").length
    readonly property string folder: Plugins.option("download", "folder", "").replace(/^~/, Paths.home) || Quickshell.env("XDG_DOWNLOAD_DIR") || `${Paths.home}/Downloads`
    property int last: 0

    function change(id: int, changes: var): void {
        jobs = jobs.map(j => j.id === id ? Object.assign({}, j, changes) : j);
    }

    function add(address: string, sound: bool): void {
        jobs = [{ id: ++last, address: address.trim(), sound, state: "waits", title: "", done: 0, speed: "", left: "", file: "", problem: "" }, ...jobs].slice(0, 50);
        next();
    }
    function stop(job: var): void {
        change(job.id, { state: "stopped" });
        if (worker.job === job.id)
            worker.running = false;
    }
    function again(job: var): void {
        jobs = jobs.filter(j => j.id !== job.id);
        add(job.address, job.sound);
    }
    function clear(): void {
        jobs = jobs.filter(j => j.state === "runs" || j.state === "waits");
    }

    function next(): void {
        const job = [...jobs].reverse().find(j => j.state === "waits");
        if (!job || worker.running)
            return;
        const height = Plugins.option("download", "height", 1080);
        const browser = Plugins.option("download", "cookies", "");
        worker.job = job.id;
        const here = `${Paths.cache}/downloads/${Qt.md5(`${job.address} ${job.sound}`)}`;
        worker.command = [Plugins.path("download", "download.sh"), folder, here, "yt-dlp", "--newline", "--progress", "--no-simulate", "--no-warnings", "--color", "never",
            "--progress-template", "download:aether|%(progress._percent_str)s|%(progress._speed_str)s|%(progress._eta_str)s",
            "--print", "before_dl:title|%(title)s",
            "--paths", here, "--output", "%(title).150B.%(ext)s", "--embed-metadata",
            Plugins.option("download", "lists", false) ? "--yes-playlist" : "--no-playlist",
            ...(browser ? ["--cookies-from-browser", browser] : []),
            ...(job.sound ? ["--extract-audio", "--audio-quality", "0", "--audio-format", Plugins.option("download", "sound", "mp3"), "--embed-thumbnail"] : height ? ["--format-sort", `res:${height}`] : []),
            ...(!job.sound && Plugins.option("download", "words", false) ? ["--write-subs", "--embed-subs", "--sub-langs", `${Qt.locale().name.split("_")[0]}.*,en.*`] : []),
            "--", job.address];
        change(job.id, { state: "runs" });
        worker.running = true;
    }

    Process {
        id: worker
        property int job: 0
        stdout: SplitParser {
            onRead: line => {
                const [kind, ...rest] = line.split("|");
                if (kind === "aether")
                    root.change(worker.job, { done: parseFloat(rest[0]) / 100 || 0, speed: rest[1].trim().replace(/^(NA|Unknown.*)$/, ""), left: rest[2].trim().replace(/^(NA|Unknown.*)$/, "") });
                else if (kind === "title")
                    root.change(worker.job, { title: rest.join("|") });
                else if (kind === "file")
                    root.change(worker.job, { file: rest.join("|") });
            }
        }
        stderr: StdioCollector {
            id: said
        }
        onExited: code => {
            const job = root.jobs.find(j => j.id === worker.job);
            if (job?.state === "runs") {
                const problem = code === 0 ? job.file ? "" : "There was nothing to load" : code === 127 ? "yt-dlp is not installed"
                    : said.text.trim().split("\n").filter(l => /^ERROR/.test(l)).pop()?.replace(/^ERROR:\s*(\[[^\]]*\]\s*)?/, "").replace(/.*audio codec.*/, "There is no sound in it").split(/;|\. | \(caused/)[0].slice(0, 200) || "It did not work";
                root.change(job.id, { state: problem ? "failed" : "done", problem, done: problem ? job.done : 1 });
                teller.createObject(root, { job: root.jobs.find(j => j.id === job.id) });
            }
            root.next();
        }
    }
    readonly property bool busy: now !== null
    onBusyChanged: Idle.atWork += busy ? 1 : -1
    Component.onDestruction: {
        if (busy)
            Idle.atWork--;
    }

    Component {
        id: teller
        Process {
            id: told
            property var job
            running: true
            command: ["notify-send", "--app-name=Downloads", `--icon=${job.problem ? "dialog-error" : job.sound ? "audio-x-generic" : "video-x-generic"}`, ...(job.problem ? [] : ["--action=default=Open", "--action=open=Open", "--action=folder=Folder"]), "--",
                job.problem ? "Could not load it" : job.title || "It is there", job.problem || job.file.replace(Paths.home, "~")]
            stdout: StdioCollector {
                onStreamFinished: {
                    const choice = text.trim();
                    if (choice === "folder")
                        Capture.showInFolder(told.job.file);
                    else if (choice)
                        Apps.openWith(told.job.file);
                }
            }
            onExited: destroy()
        }
    }

    // ----- where to find it -----

    /** The link that you copied last, or else the panel to paste one. */
    function copied(sound: bool): void {
        clipboard.sound = sound;
        clipboard.running = true;
    }
    Process {
        id: clipboard
        property bool sound: false
        command: ["wl-paste", "--type", "text", "--no-newline"]
        stdout: StdioCollector {
            onStreamFinished: {
                const address = text.trim();
                if (/^https?:\/\/\S+$/.test(address)) {
                    root.add(address, clipboard.sound);
                    Indicator.say("download", "Loading it");
                } else {
                    Visibilities.open("download", "");
                }
            }
        }
    }

    function results(text: string): var {
        const address = text.trim();
        if (!/^https?:\/\/\S+\.\S+$/.test(address))
            return [];
        return [["Download the video", "video_file", false], ["Download only the sound", "audio_file", true]].map(([name, symbol, sound], i) => ({
            key: `download:${i}`, name, desc: "With yt-dlp", symbol, score: 400 - i, run: () => {
                add(address, sound);
                Indicator.say("download", "Loading it");
            }
        }));
    }

    readonly property var actions: [
        { id: "downloads", name: "Downloads", desc: "Videos and sound from the web", symbol: "download", words: "yt-dlp youtube video", run: () => Visibilities.toggle("download", "") },
        { id: "downloadVideo", name: "Download the video of the copied link", symbol: "video_file", words: "yt-dlp youtube", run: arg => arg ? add(arg, false) : copied(false) },
        { id: "downloadSound", name: "Download the sound of the copied link", symbol: "audio_file", words: "yt-dlp youtube music mp3", run: arg => arg ? add(arg, true) : copied(true) }
    ]
    readonly property var tiles: [
        { id: "download", name: "Downloads", icon: () => "download", sub: () => now ? `${Math.floor(now.done * 100)} %${waiting ? `, ${waiting} waiting` : ""}` : "Paste a link", on: () => busy, run: () => Visibilities.open("download", "") }
    ]

    LazyLoader {
        active: Visibilities.current === "download"
        DownloadPanel {
            main: root
        }
    }
}

import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.utils
import qs.widgets
import "sounds.js" as Sounds

/** Plays a mix of sounds with one mpv, which makes them while it plays. */
Scope {
    id: root

    // { id, name, icon, make }, those of your own at the end
    readonly property var sounds: [...Sounds.all, ...Plugins.option("calm", "own", []).map((s, i) => ({
        id: `own:${s.file}`, name: s.name, icon: "music_note", own: true, make: `amovie=${Paths.runtime}/aether-calm/${i}:loop=0,aresample=48000,aformat=channel_layouts=stereo`
    }))]
    property var mix: Plugins.option("calm", "mix", ({ rain: 0.6 }))        // { id: 0..1 }
    readonly property real volume: Plugins.option("calm", "volume", 0.7)
    property bool playing: false
    property real endsAt: 0             // 0 = plays until you stop it
    readonly property var names: sounds.filter(s => mix[s.id]).map(s => s.name)

    function play(): void {
        if (!names.length)
            return Visibilities.open("calm", "");
        playing = true;
        change();
    }
    function stop(): void {
        playing = false;
        endsAt = 0;
        player?.leave();
        player = null;
    }
    function toggle(): void {
        playing ? stop() : play();
    }
    function set(id: string, level: real): void {
        const next = Object.assign({}, mix);
        if (level > 0)
            next[id] = level;
        else
            delete next[id];
        mix = next;
        Plugins.setOption("calm", "mix", next);
        if (!Object.keys(next).length)
            return stop();
        playing = true;
        soon.restart();
    }
    function setVolume(level: real): void {
        Plugins.setOption("calm", "volume", Math.max(0.05, Math.min(1, level)));
        if (playing)
            soon.restart();
    }
    function stopIn(minutes: int): void {
        endsAt = minutes ? Date.now() + minutes * 60000 : 0;
        if (minutes && !playing)
            play();
    }

    onPlayingChanged: Idle.atWork += playing ? 1 : -1
    Component.onDestruction: {
        if (playing)
            Idle.atWork--;
    }
    Timer {
        // While a slider moves, once is enough
        id: soon
        interval: 250
        onTriggered: root.change()
    }
    Timer {
        running: root.playing && root.endsAt > 0
        interval: 5000
        repeat: true
        onTriggered: {
            if (Date.now() < root.endsAt)
                return;
            // Fades out
            root.start(20);
            root.playing = false;
            root.endsAt = 0;
            root.player = null;
        }
    }

    // ----- the player -----

    property var player: null

    function change(): void {
        if (playing)
            start(0);
    }
    /** A new one takes over from the old one, so there is no gap. */
    function start(end: int): void {
        const parts = sounds.filter(s => mix[s.id]).map(s => ({ make: s.make, level: Math.min(1, mix[s.id]) * volume }));
        const old = player;
        player = maker.createObject(root, { graph: Sounds.graph(parts, end), end });
        old?.leave();
    }
    Component {
        id: maker
        Process {
            id: one
            property string graph
            property int end: 0
            property bool leaving: false
            function leave(): void {
                leaving = true;
                late.start();
            }
            readonly property Timer late: Timer {
                interval: 600
                onTriggered: one.running = false
            }
            running: true
            // Files of yours get simple names, because the ones that they have could mean something in the filters.
            // mpv makes 15 seconds at once and then rests: that needs a tenth of the power
            command: ["sh", "-c", 'here=$1 graph=$2 end=$3; shift 3; mkdir -p "$here"; n=0; for file; do ln -sfn -- "$file" "$here/$n"; n=$((n + 1)); done; exec mpv --no-config --no-video --no-terminal --cache=yes --cache-secs=20 --demuxer-readahead-secs=20 --demuxer-hysteresis-secs=5 --force-media-title="Calm sounds" --audio-client-name=aether-calm ${end:+--length="$end"} "av://lavfi:$graph"', "sh",
                `${Paths.runtime}/aether-calm`, graph, end ? `${end}` : "", ...Plugins.option("calm", "own", []).map(s => s.file)]
            onExited: code => {
                if (!leaving && !end) {
                    root.stop();
                    Indicator.say("spa", code === 127 ? "mpv is not installed" : "The sounds stopped");
                }
                destroy();
            }
        }
    }

    // ----- your own -----

    FilePicker {
        id: picker
    }
    function add(): void {
        picker.choose("A sound that repeats", ["Sounds (*.mp3 *.ogg *.opus *.flac *.wav *.m4a)"], path => {
            Plugins.setOption("calm", "own", [...Plugins.option("calm", "own", []).filter(s => s.file !== path), { name: path.split("/").pop().replace(/\.\w+$/, ""), file: path }]);
            set(`own:${path}`, 0.6);
        });
    }
    function remove(sound: var): void {
        set(sound.id, 0);
        Plugins.setOption("calm", "own", Plugins.option("calm", "own", []).filter(s => `own:${s.file}` !== sound.id));
    }

    // ----- where to find it -----

    readonly property var actions: [
        { id: "calm", name: "Calm sounds", desc: "Rain, the sea, a fire and more", symbol: "spa", words: "noise ambient relax sleep focus white brown", run: () => Visibilities.toggle("calm", "") },
        { id: "calmToggle", name: playing ? "Stop the calm sounds" : "Play the calm sounds", desc: names.join(", "), symbol: "spa", words: "noise ambient rain", run: () => toggle() }
    ]
    readonly property var tiles: [
        { id: "calm", name: "Calm sounds", icon: () => "spa", sub: () => playing ? names.join(", ") : "Off", on: () => playing, run: () => toggle() }
    ]

    LazyLoader {
        active: Visibilities.current === "calm"
        CalmPanel {
            main: root
        }
    }
}

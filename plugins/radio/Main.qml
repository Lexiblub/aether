import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** Plays a station with mpv. Nothing is fetched before you press play. */
Scope {
    id: root

    readonly property var first: [
        { name: "SomaFM Groove Salad", address: "https://ice2.somafm.com/groovesalad-256-mp3" },
        { name: "SomaFM Drone Zone", address: "https://ice2.somafm.com/dronezone-256-mp3" },
        { name: "SomaFM DEF CON Radio", address: "https://ice2.somafm.com/defcon-256-mp3" },
        { name: "Radio Paradise", address: "https://stream.radioparadise.com/aac-320" }
    ]
    readonly property var stations: Plugins.option("radio", "stations", first)
    readonly property bool playing: player.running
    property var station: null
    property string title: ""           // what the station plays right now
    property string problem: ""

    function play(what: var): void {
        player.running = false;
        title = problem = "";
        station = what;
        player.running = true;
        Plugins.setOption("radio", "last", what.name);
    }

    function stop(): void {
        player.running = false;
    }

    function toggle(): void {
        if (playing)
            return stop();
        const last = station ?? stations.find(s => s.name === Plugins.option("radio", "last", "")) ?? stations[0];
        if (last)
            play(last);
    }

    function step(by: int): void {
        const at = stations.findIndex(s => s.name === station?.name);
        if (stations.length)
            play(stations[(at + by + stations.length) % stations.length]);
    }

    Process {
        id: player
        property string said: ""
        command: ["mpv", "--no-video", "--no-ytdl", "--no-terminal", "--msg-level=all=no", "--term-playing-msg=", "--force-window=no", `--force-media-title=${root.station?.name ?? ""}`,
            `--volume=${Plugins.option("radio", "volume", 80)}`, `--input-ipc-server=${Quickshell.env("XDG_RUNTIME_DIR")}/aether-radio`, "--", root.station?.address ?? ""]
        onExited: code => {
            if (code !== 0 && code !== 4 && code !== 15)
                root.problem = code === 127 ? "mpv is not installed" : "The station does not answer";
            if (root.problem)
                Indicator.say("radio", root.problem);
        }
    }

    // mpv tells what is playing, and does what it is told
    Socket {
        id: line
        path: `${Quickshell.env("XDG_RUNTIME_DIR")}/aether-radio`
        connected: false
        onConnectionStateChanged: {
            if (connected)
                write('{"command":["observe_property",1,"metadata"]}\n');
            flush();
        }
        parser: SplitParser {
            onRead: text => {
                try {
                    const said = JSON.parse(text);
                    if (said.name === "metadata")
                        root.title = said.data?.["icy-title"] ?? "";
                } catch (e) {}
            }
        }
    }
    Timer {
        running: player.running && !line.connected
        interval: 700
        repeat: true
        onTriggered: line.connected = true
    }
    Connections {
        target: player
        function onRunningChanged(): void {
            if (!player.running)
                line.connected = false;
        }
    }

    function volume(value: real): void {
        Plugins.setOption("radio", "volume", Math.round(value));
        if (line.connected) {
            line.write(`{"command":["set_property","volume",${Math.round(value)}]}\n`);
            line.flush();
        }
    }

    // ----- where to find it -----

    readonly property list<var> actions: [
        { id: "radio", name: "Radio on or off", desc: "The station that played last", symbol: "radio", words: "music stream", run: arg => arg ? play(stations.find(s => s.name.toLowerCase().includes(arg.toLowerCase())) ?? { name: arg, address: arg }) : toggle() },
        { id: "radioNext", name: "Next radio station", symbol: "skip_next", run: () => step(1) }
    ]
    readonly property list<var> tiles: [
        { id: "radio", name: "Radio", icon: () => "radio", sub: () => playing ? title || station.name : "Off", on: () => playing, run: () => toggle() }
    ]

    function results(text: string): var {
        const words = text.match(/^radio\b\s*(.*)$/i);
        if (!words)
            return [];
        const list = words[1] ? Plugins.rank(words[1], stations, s => [s.name]).map(r => r.item) : stations;
        return [
            ...(playing ? [{ name: `Stop ${station.name}`, desc: title, symbol: "stop_circle", run: () => stop() }] : []),
            ...list.map(s => ({ name: s.name, desc: "Radio", symbol: "radio", run: () => play(s) }))
        ];
    }

    property Component media: RowLayout {
        visible: root.playing
        spacing: Appearance.padding.normal

        MaterialIcon {
            text: "radio"
            color: Theme.primary
        }
        ColumnLayout {
            spacing: 0
            StyledText {
                Layout.fillWidth: true
                text: root.station?.name ?? ""
                font.weight: 600
            }
            StyledText {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.title
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
        }
        IconButton {
            icon: "stop"
            onClicked: root.stop()
        }
        IconButton {
            icon: "skip_next"
            onClicked: root.step(1)
        }
    }
}

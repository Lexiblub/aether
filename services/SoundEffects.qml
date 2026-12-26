pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick
import qs.config
import qs.utils

/**
 * An equalizer for what you hear, and a microphone without the noise around you. PipeWire can
 * do both by itself: this only starts it a second time with a small config, while one of them is
 * on. WirePlumber puts these filters before the speakers or after the microphone that you use, so
 * they also work after you plug in headphones.
 */
Singleton {
    id: root

    readonly property list<int> places: [31, 63, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]      // Hz
    readonly property var presets: ({
        "Flat": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
        "Laptop speakers": [-12, -6, 3, 4, 2, 0, 1, 3, 3, 2],
        "More bass": [6, 6, 5, 3, 1, 0, 0, 0, 0, 0],
        "Clear voices": [-6, -5, -3, -1, 1, 3, 4, 3, 1, 0],
        "At night": [-8, -6, -4, -2, 0, 1, 2, 1, -1, -3],
        "Bright": [0, 0, 0, 0, 0, 1, 2, 4, 5, 6],
        "Loud and full": [5, 4, 2, 0, -1, -1, 0, 2, 4, 5]
    })
    readonly property list<real> bands: Config.sound.bands.length === 10 ? Config.sound.bands : presets.Flat
    readonly property string preset: Object.keys(presets).find(p => presets[p].every((v, i) => Math.abs(v - bands[i]) < 0.05)) ?? ""

    property string cleaner: ""         // the plugin that knows voices from noise, "" = not installed
    readonly property bool canClean: cleaner !== ""
    readonly property bool cleaning: Config.sound.cleanMicrophone && canClean

    /** Everything that a profile for headphones asks for, such as those of AutoEq: { kind, at, gain, q }. */
    property var profile: null
    property real profileGain: 0

    // The filters in the order that the sound goes through them. The first one only makes room for the louder ones
    readonly property var chain: profile ? [{ kind: "bq_highshelf", at: 0, gain: profileGain, q: 1 }, ...profile]
        : [{ kind: "bq_highshelf", at: 0, gain: -Math.max(0, ...bands), q: 1 },
            ...places.map((at, i) => ({ kind: i === 0 ? "bq_lowshelf" : i === places.length - 1 ? "bq_highshelf" : "bq_peaking", at, gain: bands[i], q: i === 0 || i === places.length - 1 ? 0.7 : 1.41 }))]

    // Another number is told while it runs. Other filters need a new start
    readonly property string shape: `${Config.sound.equalizer ? chain.map(f => `${f.kind} ${f.at} ${f.q}`).join() : ""}|${cleaning}`
    readonly property string gains: chain.map(f => f.gain.toFixed(1)).join()
    onShapeChanged: again.restart()
    onGainsChanged: soon.start()

    function use(name: string): void {
        Config.sound.headphones = "";
        Config.sound.bands = presets[name];
    }

    function setBand(index: int, gain: real): void {
        Config.sound.headphones = "";
        Config.sound.bands = bands.map((v, i) => i === index ? gain : v);
    }

    function config(): string {
        const f = v => v.toFixed(4);
        const modules = [];
        if (Config.sound.equalizer)
            modules.push(`{ name = libpipewire-module-filter-chain
    args = {
        node.description = "Equalizer"
        media.name = "Equalizer"
        filter.graph = {
            nodes = [
${chain.map((c, i) => `                { type = builtin name = band${i} label = ${c.kind} control = { Freq = ${f(c.at)} Q = ${f(c.q)} Gain = ${f(c.gain)} } }`).join("\n")}
            ]
            links = [
${chain.slice(1).map((c, i) => `                { output = "band${i}:Out" input = "band${i + 1}:In" }`).join("\n")}
            ]
        }
        audio.channels = 2
        audio.position = [ FL FR ]
        capture.props = { node.name = "aether_equalizer" media.class = Audio/Sink filter.smart = true filter.smart.name = "aether-equalizer" }
        playback.props = { node.name = "aether_equalizer.out" node.passive = true }
    } }`);
        if (cleaning)
            modules.push(`{ name = libpipewire-module-filter-chain
    args = {
        node.description = "Without noise"
        media.name = "Without noise"
        filter.graph = {
            nodes = [
                { type = ladspa name = voice plugin = "${cleaner}" label = noise_suppressor_mono
                    control = { "VAD Threshold (%)" = 50.0 "VAD Grace Period (ms)" = 200 "Retroactive VAD Grace (ms)" = 0 } }
            ]
        }
        audio.rate = 48000
        audio.channels = 1
        audio.position = [ MONO ]
        capture.props = { node.name = "aether_clean.in" node.passive = true }
        playback.props = { node.name = "aether_clean" media.class = Audio/Source filter.smart = true filter.smart.name = "aether-clean" }
    } }`);
        return `# Written by Aether, for the equalizer and the clean microphone
context.properties = { log.level = 0 }
context.spa-libs = {
    audio.convert.* = audioconvert/libspa-audioconvert
    support.* = support/libspa-support
}
context.modules = [
    { name = libpipewire-module-rt args = { nice.level = -11 } flags = [ ifexists nofail ] }
    { name = libpipewire-module-protocol-native }
    { name = libpipewire-module-client-node }
    { name = libpipewire-module-adapter }
    ${modules.join("\n    ")}
]
`;
    }

    Timer {
        id: again
        interval: 150
        onTriggered: {
            filters.running = false;
            if (Config.sound.equalizer || root.cleaning) {
                file.setText(root.config());
                filters.running = true;
            }
        }
    }

    FileView {
        id: file
        path: `${Paths.runtime}/aether-sound.conf`
        preload: false
        printErrors: false
        blockWrites: true
    }

    Process {
        id: filters
        command: ["pipewire", "-c", file.path]
    }

    Timer {
        // While you drag a slider, not more often than anyone can hear
        id: soon
        interval: 60
        onTriggered: {
            const node = Pipewire.nodes.values.find(n => n.name === "aether_equalizer");
            if (node && filters.running)
                teller.exec(["pw-cli", "set-param", `${node.id}`, "Props", `{ params = [ ${root.chain.map((c, i) => `"band${i}:Gain" ${c.gain.toFixed(4)}`).join(" ")} ] }`]);
        }
    }
    Process {
        id: teller
    }

    Process {
        // From the package noise-suppression-for-voice
        running: true
        command: ["sh", "-c", `for d in $(echo "\${LADSPA_PATH:-}" | tr : ' ') /usr/lib/ladspa /usr/local/lib/ladspa; do [ -r "$d/librnnoise_ladspa.so" ] && echo "$d/librnnoise_ladspa.so" && exit; done`]
        stdout: StdioCollector {
            onStreamFinished: root.cleaner = text.trim()
        }
    }

    // ----- a profile for your headphones, as AutoEq writes them -----

    FileView {
        path: Config.sound.headphones ? Paths.expandHome(Config.sound.headphones) : ""
        printErrors: false
        onPathChanged: {
            if (!path)
                root.profile = null;
        }
        onLoaded: {
            const kinds = { PK: "bq_peaking", PEQ: "bq_peaking", LS: "bq_lowshelf", LSC: "bq_lowshelf", LSQ: "bq_lowshelf", HS: "bq_highshelf", HSC: "bq_highshelf", HSQ: "bq_highshelf", LP: "bq_lowpass", LPQ: "bq_lowpass", HP: "bq_highpass", HPQ: "bq_highpass", NO: "bq_notch" };
            const found = [];
            let before = 0;
            for (const line of text().split("\n")) {
                const gain = line.match(/^\s*Preamp:\s*(-?[\d.]+)/i);
                if (gain)
                    before = parseFloat(gain[1]);
                const f = line.match(/^\s*Filter\s*\d*:\s*ON\s+(\w+)\s+Fc\s+([\d.]+)\s*Hz(?:\s+Gain\s+(-?[\d.]+)\s*dB)?(?:\s+Q\s+([\d.]+))?/i);
                if (f && kinds[f[1].toUpperCase()])
                    found.push({ kind: kinds[f[1].toUpperCase()], at: parseFloat(f[2]), gain: parseFloat(f[3] ?? "0"), q: parseFloat(f[4] ?? "0.7") });
            }
            root.profileGain = before;
            root.profile = found.length ? found : null;
        }
        onLoadFailed: root.profile = null
    }
}

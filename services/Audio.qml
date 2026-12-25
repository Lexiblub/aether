pragma Singleton
import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import qs.config

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property bool micMuted: source?.audio?.muted ?? false

    // Speakers and headphones, microphones, and the apps that play or record. Not the filters of SoundEffects
    readonly property list<var> nodes: Pipewire.nodes.values.filter(n => n.audio && !n.name.startsWith("aether_"))
    readonly property list<var> outputs: nodes.filter(n => n.isSink && !n.isStream)
    readonly property list<var> inputs: nodes.filter(n => !n.isSink && !n.isStream)
    readonly property list<var> players: nodes.filter(n => n.isSink && n.isStream)
    readonly property list<var> recorders: nodes.filter(n => !n.isSink && n.isStream)

    readonly property real loudest: Config.sound.boost ? 1.5 : 1

    function nameOf(node): string {
        return node?.nickname || node?.description || node?.name || "";
    }

    function appOf(node): string {
        return node?.properties["application.name"] || node?.properties["media.name"] || nameOf(node);
    }

    function iconOf(node): string {
        const p = node?.properties ?? {};
        return p["application.icon-name"] || Windows.icon(p["application.process.binary"] || p["application.name"] || "");
    }

    function symbolOf(node): string {
        const what = `${node?.properties["device.form-factor"] ?? ""} ${node?.properties["device.icon-name"] ?? ""} ${nameOf(node)} ${node?.name ?? ""}`.toLowerCase();
        if (!node?.isSink)
            return /headset|headphone|bluez/.test(what) ? "headset_mic" : /webcam|camera/.test(what) ? "photo_camera_front" : "mic";
        return /headset|headphone|earbud|bluez/.test(what) ? "headphones" : /hdmi|displayport|monitor|tv/.test(what) ? "tv" : "speaker";
    }

    /** Everything that plays or records goes through this one from now on. */
    function choose(node): void {
        if (node.isSink)
            Pipewire.preferredDefaultAudioSink = node;
        else
            Pipewire.preferredDefaultAudioSource = node;
    }

    function nextOutput(): void {
        const next = outputs[(outputs.findIndex(n => n.id === sink?.id) + 1) % Math.max(1, outputs.length)];
        if (!next)
            return;
        choose(next);
        Indicator.say(symbolOf(next), nameOf(next));
    }

    signal volumeAdjusted()
    signal micAdjusted()

    PwObjectTracker {
        objects: [root.sink, root.source]
    }

    // Volume keys can be bound outside of Aether too. Show every change, except
    // the ones that only come from switching to other speakers or headphones.
    onSinkChanged: switched.restart()
    onVolumeChanged: if (!switched.running) volumeAdjusted()
    onMutedChanged: if (!switched.running) volumeAdjusted()
    onMicMutedChanged: if (!switched.running) micAdjusted()

    Timer {
        id: switched
        interval: 1500
        running: true
    }

    function setVolume(v: real): void {
        if (!sink?.ready || !sink?.audio)
            return;
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(loudest, v));
        volumeAdjusted();
    }

    function increment(): void { setVolume(volume + Config.sound.step / 100); }
    function decrement(): void { setVolume(volume - Config.sound.step / 100); }

    /** The same on both ears. WirePlumber remembers it. */
    function setMono(on: bool): void {
        Quickshell.execDetached(["wpctl", "settings", "--save", "node.features.audio.mono", `${on}`]);
    }

    function toggleMute(): void {
        if (sink?.ready && sink?.audio) {
            sink.audio.muted = !sink.audio.muted;
            volumeAdjusted();
        }
    }

    // ----- hold a key to talk -----

    readonly property bool hush: Config.sound.pushToTalk
    onHushChanged: listen(!hush)
    onSourceChanged: {
        switched.restart();
        if (hush)
            listen(false);
    }

    function listen(on: bool): void {
        if (source?.ready && source?.audio && source.audio.muted === on)
            source.audio.muted = !on;
    }

    function toggleMicMute(): void {
        if (source?.ready && source?.audio) {
            source.audio.muted = !source.audio.muted;
            micAdjusted();
        }
    }
}

pragma Singleton
import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property bool micMuted: source?.audio?.muted ?? false

    signal volumeAdjusted()

    PwObjectTracker {
        objects: [root.sink, root.source]
    }

    function setVolume(v: real): void {
        if (!sink?.ready || !sink?.audio)
            return;
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(1, v));
        volumeAdjusted();
    }

    function increment(): void { setVolume(volume + 0.05); }
    function decrement(): void { setVolume(volume - 0.05); }

    function toggleMute(): void {
        if (sink?.ready && sink?.audio) {
            sink.audio.muted = !sink.audio.muted;
            volumeAdjusted();
        }
    }

    function toggleMicMute(): void {
        if (source?.ready && source?.audio)
            source.audio.muted = !source.audio.muted;
    }
}

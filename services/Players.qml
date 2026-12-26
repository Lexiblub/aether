pragma Singleton
import Quickshell
import Quickshell.Services.Mpris
import QtQuick

Singleton {
    id: root

    readonly property list<MprisPlayer> list: Mpris.players.values
    property MprisPlayer manual: null

    readonly property MprisPlayer active: {
        if (manual && list.includes(manual))
            return manual;
        return list.find(p => p.isPlaying) ?? list[0] ?? null;
    }

    readonly property bool isPlaying: active?.isPlaying ?? false
    readonly property string title: active?.trackTitle || "Nothing playing"
    readonly property string artist: active?.trackArtist || ""
    readonly property string artUrl: safeArt(active?.trackArtUrl || "")

    // Players do not say how far they are, someone has to ask. Only while a panel shows it.
    property int watchers: 0

    Timer {
        interval: 500
        running: root.watchers > 0 && root.isPlaying
        repeat: true
        onTriggered: root.active?.positionChanged()
    }

    /** Covers may come from the web: Spotify gives an address, not a file. */
    function safeArt(url: string): string {
        return /^(https:|file:|data:image|\/)/.test(url) ? url.replace(/^\//, "file:///") : "";
    }

    function time(seconds: real): string {
        const s = Math.max(0, Math.round(seconds));
        const two = n => String(n).padStart(2, "0");
        return s >= 3600 ? `${Math.floor(s / 3600)}:${two(Math.floor(s / 60) % 60)}:${two(s % 60)}` : `${Math.floor(s / 60)}:${two(s % 60)}`;
    }

    function nameOf(player): string {
        return player?.identity || "Player";
    }

    function cycleLoop(): void {
        if (active?.loopSupported)
            active.loopState = active.loopState === MprisLoopState.None ? MprisLoopState.Playlist
                : active.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None;
    }

    function nextPlayer(): void {
        if (list.length > 1)
            manual = list[(list.indexOf(active) + 1) % list.length];
    }

    function playPause(): void {
        if (active?.canTogglePlaying)
            active.togglePlaying();
    }

    function next(): void {
        if (active?.canGoNext)
            active.next();
    }

    function previous(): void {
        if (active?.canGoPrevious)
            active.previous();
    }
}

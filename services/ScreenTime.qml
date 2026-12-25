pragma Singleton
import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.config
import qs.utils

/**
 * How long you use which app. Off until you turn it on, and never leaves this laptop
 * (~/.local/state/aether/screentime.json). It only notes when you switch to another
 * window, so it costs nothing in between.
 */
Singleton {
    id: root

    readonly property bool enabled: Config.time.screenTime
    readonly property var days: memory.value        // { "2026-12-25": { firefox: seconds } }

    property string app: ""
    property real since: 0

    readonly property string now: enabled && !Visibilities.locked && !Idle.screenOff ? Hyprland.activeToplevel?.wayland?.appId ?? "" : ""
    onNowChanged: turn(now)

    function dayOf(ms: real): string {
        const d = new Date(ms);
        return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`;
    }

    function turn(next: string): void {
        const seconds = (Date.now() - since) / 1000;
        // Longer than the laptop could be awake without a sign of you: it was asleep
        if (app && seconds >= 1)
            note(app, Math.min(seconds, 4 * 3600));
        app = next;
        since = Date.now();
    }

    function note(id: string, seconds: real): void {
        const today = dayOf(Date.now());
        const all = Object.assign({}, memory.value);
        const day = Object.assign({}, all[today]);
        day[id] = Math.round((day[id] ?? 0) + seconds);
        all[today] = day;
        for (const old of Object.keys(all).sort().slice(0, -60))
            delete all[old];
        memory.value = all;
        write.start();
    }

    /** Brings the numbers up to date, for whoever shows them. */
    function flush(): void {
        if (app)
            turn(app);
    }

    function forget(): void {
        memory.save({});
    }

    Timer {
        // Not for every window: the disk should sleep, too
        id: write
        interval: 120000
        onTriggered: memory.save(memory.value)
    }

    Component.onDestruction: {
        if (enabled)
            memory.save(memory.value);
    }

    StateFile {
        id: memory
        name: "screentime"
        value: ({})
    }
}

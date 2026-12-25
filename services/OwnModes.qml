pragma Singleton
import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.config
import qs.utils

/**
 * Modes that you make yourself, such as "Work" or "Evening": several settings that change
 * together, and go back when the mode ends. They start by hand or by themselves, at a time,
 * in a Wi-Fi network, with a second screen, or while an app is open. One at a time.
 *
 *   Config.modes.list    { name, symbol, does: { quiet: true, volume: 30 }, when: { from, to, days, wifi, screens, plugged, app } }
 */
Singleton {
    id: root

    readonly property var list: [...Config.modes.list]
    property string active: file.value.name ?? ""           // its name, "" = none
    property bool byItself: file.value.byItself ?? false    // it started by itself, so it also ends by itself
    readonly property var current: list.find(m => m.name === active) ?? null

    // Everything that a mode can change: how it is now, and how to set it
    readonly property var parts: [
        { id: "quiet", name: "Do not disturb", kind: "switch", now: () => Notifs.dnd, set: v => Notifs.dnd = v },
        { id: "awake", name: "Keep awake", kind: "switch", now: () => Idle.keepAwake, set: v => Idle.keepAwake = v },
        { id: "dark", name: "Dark colors", kind: "switch", now: () => Theme.isDark, set: v => Schemes.setDark(v) },
        { id: "night", name: "Night light", kind: "switch", now: () => NightLight.manual ?? null, set: v => NightLight.manual = v ?? undefined },
        { id: "gray", name: "Only gray", kind: "switch", now: () => Config.filters.gray > 0, set: v => Config.filters.gray = v ? 1 : 0 },
        { id: "focus", name: "Focus mode", kind: "switch", now: () => Modes.focus, set: v => Modes.focus = v },
        { id: "bar", name: "Hide the bar", kind: "switch", now: () => Config.bar.hide === "always", set: v => Config.bar.hide = v ? "always" : "never" },
        { id: "dock", name: "Dock", kind: "switch", now: () => Config.dock.enabled, set: v => Config.dock.enabled = v },
        { id: "volume", name: "Volume", kind: "percent", now: () => Math.round(Audio.volume * 100), set: v => Audio.setVolume(v / 100) },
        { id: "brightness", name: "Brightness", kind: "percent", when: () => Brightness.available, now: () => Math.round(Brightness.value * 100), set: v => Brightness.set(v / 100) },
        { id: "microphone", name: "Microphone", kind: "switch", now: () => !Audio.micMuted, set: v => { if (v === Audio.micMuted) Audio.toggleMicMute(); } },
        { id: "power", name: "Power profile", kind: "choice", options: ["power-saver", "balanced", "performance"], names: { "power-saver": "Saver", balanced: "Balanced", performance: "Performance" },
            when: () => Power.available, now: () => Power.profile, set: v => Power.select(v) },
        { id: "wifi", name: "Wi-Fi", kind: "switch", when: () => Network.wifi !== null, now: () => Network.wifiEnabled, set: v => { if (v !== Network.wifiEnabled) Network.toggleWifi(); } },
        { id: "bluetooth", name: "Bluetooth", kind: "switch", when: () => BluetoothSvc.available, now: () => BluetoothSvc.powered, set: v => { if (v !== BluetoothSvc.powered) BluetoothSvc.togglePower(); } },
        // These do not go back
        { id: "arrangement", name: "Open an arrangement", kind: "choice", options: Arrangements.list.map(a => a.name), names: {}, when: () => Arrangements.list.length > 0 },
        { id: "start", name: "Command at the start", kind: "text", placeholder: "Such as: firefox" },
        { id: "end", name: "Command at the end", kind: "text", placeholder: "Such as: aether do lock" }
    ]

    // What has to be true for a mode to start by itself. All of them, if there are several
    readonly property var conditions: [
        { id: "time", name: "At a time" },
        { id: "days", name: "On some days" },
        { id: "wifi", name: "In a Wi-Fi network" },
        { id: "screens", name: "With another screen" },
        { id: "plugged", name: "With or without the charger" },
        { id: "app", name: "While an app is open" }
    ]

    /** For keys, screen corners and the launcher. */
    readonly property var actions: list.filter(m => m.name).map(m => ({
        id: `mode:${m.name}`, group: "Your modes", name: `Mode: ${m.name}`, desc: active === m.name ? "Ends it" : "Starts it", symbol: m.symbol || "tune", words: "mode routine profile", run: () => toggle(m.name)
    }))

    function toggle(name: string): void {
        if (active === name)
            stop();
        else
            start(name, false);
    }

    function start(name: string, alone: bool): void {
        const mode = list.find(m => m.name === name);
        if (!mode || active === name)
            return;
        if (active)
            stop();
        const before = {}, does = mode.does ?? {};
        for (const part of parts) {
            if (does[part.id] === undefined || !part.set || part.when && !part.when())
                continue;
            before[part.id] = part.now();
            part.set(does[part.id]);
        }
        active = name;
        byItself = alone;
        file.save({ name, byItself: alone, before, does });
        run(does.start);
        if (does.arrangement)
            Arrangements.open(does.arrangement);
        Indicator.say(mode.symbol || "tune", name);
        Hooks.fire("mode", name);
    }

    /** After a restart: some settings are not remembered, such as do not disturb. */
    function again(): void {
        const does = file.value.does ?? {};
        for (const part of parts)
            if (does[part.id] !== undefined && part.set && part.now() !== does[part.id])
                part.set(does[part.id]);
    }

    /** Everything goes back, except for what you changed yourself since then. */
    function stop(): void {
        if (!active)
            return;
        const { before, does } = file.value;
        // Backwards, as focus mode also changes do not disturb
        for (const part of [...parts].reverse())
            if (before?.[part.id] !== undefined && part.now() === does[part.id])
                part.set(before[part.id]);
        const name = active, symbol = current?.symbol || "tune";
        active = "";
        byItself = false;
        file.save({});
        run(does?.end);
        Indicator.say(symbol, `${name} is over`);
        Hooks.fire("mode", "");
    }

    function run(command): void {
        if (command)
            Quickshell.execDetached({ command: ["sh", "-c", command], workingDirectory: Paths.home });
    }

    // ----- by themselves -----

    readonly property bool timed: list.some(m => m.when?.from || m.when?.days?.length)

    SystemClock {
        id: clock
        enabled: root.timed
        precision: SystemClock.Minutes
    }

    function fits(when): bool {
        let any = false;
        const test = (asked, ok) => {
            any = any || asked;
            return !asked || ok();
        };
        const minutes = clock.date.getHours() * 60 + clock.date.getMinutes();
        const from = Notifs.minutesOf(when.from ?? ""), to = Notifs.minutesOf(when.to ?? "");
        // A night begins on the day before
        const late = when.from && from > to && minutes < to;
        const day = (clock.date.getDay() + (late ? 6 : 0)) % 7;
        return test(!!when.from, () => from <= to ? minutes >= from && minutes < to : minutes >= from || minutes < to)
            && test(when.days?.length > 0, () => when.days.includes(day))
            && test(!!when.wifi, () => Network.ssid === when.wifi)
            && test(when.screens === true, () => Quickshell.screens.length > 1)
            && test(!!when.plugged, () => Battery.pluggedIn === (when.plugged === "in"))
            && test(!!when.app, () => Hyprland.toplevels.values.some(w => Windows.app(w.wayland?.appId ?? "")?.id === when.app))
            && any;
    }

    readonly property string wanted: list.find(m => m.name && m.when && fits(m.when))?.name ?? ""
    onWantedChanged: settle.restart()

    Timer {
        // Not at once: Wi-Fi and screens come and go while the laptop wakes up
        id: settle
        interval: 3000
        running: true
        property bool first: true
        onTriggered: {
            if (first && root.active)
                root.again();
            first = false;
            if (root.active && !root.byItself)
                return;             // you chose one yourself
            if (root.wanted)
                root.start(root.wanted, true);
            else if (root.active)
                root.stop();
        }
    }

    // Renamed or deleted while it was on
    onCurrentChanged: {
        if (active && !current)
            Qt.callLater(() => { if (!root.current) root.stop(); });
    }

    StateFile {
        id: file
        name: "mode"
        value: ({})
    }
}

pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils
import "../utils/When.js" as When

/**
 * Timers, alarms, reminders, a stopwatch and pomodoro. They survive a restart. There is
 * one real timer behind all of them, set to whatever comes next, so waiting costs nothing.
 */
Singleton {
    id: root

    // { id, kind: "timer" | "alarm" | "reminder" | "pomodoro", label, at, length, days, every, off, left }
    //   at     when, in milliseconds      left   what was left when it was paused
    //   days   of the week, to repeat it  every  again after so many milliseconds
    //   off    an alarm that waits for you to turn it on
    readonly property var list: memory.value.list

    readonly property var next: {
        const waiting = list.filter(t => active(t));
        return waiting.length ? waiting.reduce((a, b) => a.at <= b.at ? a : b) : null;
    }

    property real now: Date.now()
    property int watchers: 0            // someone looks at the seconds

    function active(t): bool {
        return !t.off && t.left === undefined;
    }

    // ----- change them -----

    function save(changes): void {
        memory.save(Object.assign({}, memory.value, changes));
        now = Date.now();
    }

    function add(t): void {
        const id = Math.max(0, ...list.map(o => o.id)) + 1;
        save({ list: [...list, Object.assign({ id, kind: "timer", label: "", days: [], length: 0 }, t)] });
    }

    function change(id: int, changes): void {
        save({ list: list.map(t => t.id === id ? Object.assign({}, t, changes) : t) });
    }

    function remove(id: int): void {
        save({ list: list.filter(t => t.id !== id) });
    }

    /** "10m tea", "at 15:30 call Kim", "every 45m drink". Returns when it will ring, or "" if there is no time in it. */
    function start(text: string): string {
        const t = When.parse(text);
        if (!t)
            return "";
        const at = t.day ? t.at + 9 * 3600000 : t.at;     // only a day: at nine in the morning
        add({ kind: t.every ? "reminder" : t.length ? "timer" : t.label ? "reminder" : "alarm", at, length: t.length, label: t.label, days: t.days, every: t.every });
        return t.length ? `in ${When.duration(t.length)}` : When.describe(at);
    }

    function pause(t): void {
        change(t.id, { left: Math.max(0, t.at - Date.now()) });
    }

    function resume(t): void {
        const changed = Object.assign({}, t, { at: Date.now() + t.left });
        delete changed.left;
        save({ list: list.map(o => o.id === t.id ? changed : o) });
    }

    function longer(t, ms: real): void {
        change(t.id, t.left !== undefined ? { left: Math.max(0, t.left + ms) } : { at: Math.max(Date.now(), t.at + ms) });
    }

    /** Turns an alarm on or off. */
    function toggle(t): void {
        if (!t.off)
            return change(t.id, { off: true });
        if (t.every)
            return change(t.id, { off: false, at: When.again(t.at, t.every, Date.now()) });
        const time = new Date(t.at);
        const every = t.days.length ? t.days : [0, 1, 2, 3, 4, 5, 6];
        change(t.id, { off: false, at: When.next(every, time.getHours() * 60 + time.getMinutes(), Date.now()) });
    }

    // ----- how long still -----

    function remaining(t): real {
        return t.left !== undefined ? t.left : Math.max(0, t.at - now);
    }

    function left(t, narrow: bool): string {
        return short(remaining(t), narrow);
    }

    /** Few letters for the bar: "12 min", and "1:35" when it gets exciting. */
    function short(ms: real, narrow: bool): string {
        if (watchers > 0 && !narrow || ms < 100000)
            return When.digits(ms);
        const min = Math.round(ms / 60000);
        if (min < 60)
            return narrow ? `${min}m` : `${min} min`;
        const h = Math.floor(min / 60);
        return narrow ? `${h}h` : h < 24 ? `${h} h ${min % 60} min` : `${Math.floor(h / 24)} d`;
    }

    Timer {
        // The clock behind what the bar and the dashboard show
        interval: root.watchers > 0 || root.next && root.next.at - root.now < 130000 ? 1000 : 15000
        running: !Visibilities.locked && (root.next !== null || root.stopwatch.running)
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = Date.now()
    }

    Timer {
        // Timers stand still while the laptop sleeps, so look once a minute as well
        id: alarm
        interval: Math.max(20, Math.min(60000, (root.next?.at ?? 0) - Date.now()))
        running: root.next !== null
        repeat: true
        onTriggered: {
            root.check();
            interval = Math.max(20, Math.min(60000, (root.next?.at ?? 0) - Date.now()));
        }
    }

    onNextChanged: alarm.interval = Math.max(20, Math.min(60000, (next?.at ?? 0) - Date.now()))

    function check(): void {
        const due = list.filter(t => active(t) && t.at <= Date.now() + 15);
        if (!due.length)
            return;
        let rest = list.filter(t => !due.includes(t));
        for (const t of due) {
            const late = Date.now() - t.at > 120000;
            if (t.kind === "pomodoro") {
                nextPhase(t);
                continue;
            }
            if (t.every) {
                rest.push(Object.assign({}, t, { at: When.again(t.at, t.every, Date.now()) }));
                // While the laptop slept nobody had to drink anything
                if (!late || t.every >= 6 * 3600000)
                    nudge.createObject(root, { what: t });
                continue;
            }
            if (t.days.length) {
                const time = new Date(t.at);
                rest.push(Object.assign({}, t, { at: When.next(t.days, time.getHours() * 60 + time.getMinutes(), Date.now()) }));
            }
            ring.createObject(root, { what: t, late });
        }
        if (due.some(t => t.kind !== "pomodoro"))
            save({ list: rest });
    }

    // What comes again and again is quiet: one sound, and the message goes away by itself
    Component {
        id: nudge

        Process {
            property var what

            Component.onCompleted: {
                Hooks.fire("timer", what.label);
                if (!Notifs.dnd)
                    Quickshell.execDetached([`${Paths.scripts}/sound.sh`, "message"]);
            }
            running: true
            command: ["notify-send", "--app-name=Clock", "--icon=appointment-soon-symbolic", "--expire-time=30000", "--hint=boolean:suppress-sound:true",
                "--action=end=Stop reminding me", "--", what.label || "Reminder", `Every ${When.duration(what.every)}`]
            stdout: StdioCollector {
                onStreamFinished: {
                    if (text.trim() === "end")
                        root.remove(what.id);
                }
            }
            onExited: destroy()
        }
    }

    property int ringing: 0         // how many at this moment
    signal silence()                // stop them all

    Component {
        id: ring

        Process {
            id: bell
            property var what
            property bool late: false

            Component.onCompleted: {
                root.ringing++;
                Hooks.fire("timer", what.label);
            }
            property Connections ears: Connections {
                target: root
                function onSilence(): void {
                    bell.running = false;
                }
            }

            running: true
            command: [`${Paths.scripts}/ring.sh`, what.kind === "reminder" ? "message" : Config.time.sound, what.kind === "alarm" ? "alarm-symbolic" : "appointment-soon-symbolic",
                what.label || (what.kind === "alarm" ? "Alarm" : "Time is up"),
                what.length ? `${When.duration(what.length)} are over` : `${late ? "Was due " : ""}${When.describe(what.at)}`,
                "stop=Done", `snooze=In ${Config.time.snooze} minutes`]
            stdout: StdioCollector {
                onStreamFinished: {
                    if (text.trim() === "snooze")
                        root.add({ kind: what.kind, label: what.label, at: Date.now() + Config.time.snooze * 60000, length: 0 });
                }
            }
            onExited: {
                root.ringing--;
                destroy();
            }
        }
    }

    // ----- pomodoro: work, short break, work... and a long break after four rounds -----

    readonly property var pomodoro: list.find(t => t.kind === "pomodoro") ?? null

    function startPomodoro(): void {
        phase("work", 1);
    }

    function stopPomodoro(): void {
        if (pomodoro)
            remove(pomodoro.id);
        if (Config.time.pomodoroQuiet)
            Notifs.dnd = false;
    }

    function phase(name: string, round: int): void {
        const length = ({ work: Config.time.work, rest: Config.time.rest, long: Config.time.longRest })[name] * 60000;
        const label = ({ work: `Focus, round ${round}`, rest: "Short break", long: "Long break" })[name];
        save({ list: [...list.filter(t => t.kind !== "pomodoro"), { id: 1000000 + (Date.now() % 1000000), kind: "pomodoro", phase: name, round, label, at: Date.now() + length, length, days: [] }] });
        if (Config.time.pomodoroQuiet)
            Notifs.dnd = name === "work";
    }

    function nextPhase(t): void {
        if (t.phase !== "work")
            phase("work", t.phase === "long" ? 1 : t.round + 1);
        else
            phase(t.round % 4 === 0 ? "long" : "rest", t.round);
        Quickshell.execDetached([`${Paths.scripts}/sound.sh`, "done"]);
        Quickshell.execDetached(["notify-send", "--app-name=Clock", "--icon=appointment-soon-symbolic", "--urgency=critical", "--expire-time=8000",
            pomodoro.phase === "work" ? "Back to work" : "Time for a break", `${When.duration(pomodoro.length)}, until ${Qt.formatTime(new Date(pomodoro.at), "hh:mm")}`]);
    }

    // ----- stopwatch -----

    // { running, since, before (ms), laps: [ms] }
    readonly property var stopwatch: memory.value.stopwatch ?? { running: false, since: 0, before: 0, laps: [] }
    readonly property real stopwatchTime: stopwatch.before + (stopwatch.running ? Math.max(0, now - stopwatch.since) : 0)

    function toggleStopwatch(): void {
        const w = stopwatch;
        const at = Date.now();
        save({ stopwatch: w.running ? { running: false, since: 0, before: w.before + at - w.since, laps: w.laps } : { running: true, since: at, before: w.before, laps: w.laps } });
    }

    function lap(): void {
        now = Date.now();
        save({ stopwatch: Object.assign({}, stopwatch, { laps: [stopwatchTime, ...stopwatch.laps].slice(0, 50) }) });
    }

    function resetStopwatch(): void {
        save({ stopwatch: undefined });
    }

    StateFile {
        id: memory
        name: "timers"
        value: ({ list: [] })
    }
}

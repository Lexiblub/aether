pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils
import "../utils/Ics.js" as Ics
import "../utils/When.js" as When

/**
 * Your appointments: your own ones in ~/.local/share/aether-data/calendar.ics, calendars that
 * other programs keep on this laptop (vdirsyncer, khal...), and links that you subscribed
 * to. Everything is read when someone looks at it, or when reminders are on.
 */
Singleton {
    id: root

    property var calendars: []    // { name, own, events, zones }
    property bool loaded: false
    property bool loading: false
    property int version: 0             // goes up when something changed
    readonly property bool remind: Config.agenda.remind > 0

    readonly property string ownFile: `${Paths.files}/calendar.ics`

    // ----- ask for what happens -----

    /** What happens between two moments, in order. Each has the 'calendar' it comes from. */
    function between(from: real, to: real): var {
        const out = [];
        for (const c of calendars)
            for (const e of Ics.expand(c, from, to))
                out.push(Object.assign(e, { calendar: c.name, own: c.own, color: c.color }));
        return out.sort((a, b) => b.allDay - a.allDay && Math.floor(a.start / 864e5) === Math.floor(b.start / 864e5) ? b.allDay - a.allDay : a.start - b.start);
    }

    /** The 'color' of an appointment is the number of its calendar. */
    function colorOf(index: int): color {
        return [Theme.primary, Theme.tertiary, Theme.secondary, Theme.error][index % 4];
    }

    // ----- your own ones -----

    /** "15:00 dentist", "every monday 18:00 gym" on a day. Returns false if there is no text. */
    function add(text: string, day: real): bool {
        const t = When.parse(text);
        const label = t ? t.label : text.trim();
        if (!label)
            return false;
        let start = day, allDay = true;
        if (t && !t.day) {
            // Only a time: on the day that is selected
            const at = new Date(t.at), on = new Date(day);
            const onlyTime = !/\b(today|tomorrow|mon|tue|wed|thu|fri|sat|sun|jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)|\d[.\/-]\d+[.\/-]/i.test(text) && !t.length && !t.days.length;
            start = onlyTime ? new Date(on.getFullYear(), on.getMonth(), on.getDate(), at.getHours(), at.getMinutes()).getTime() : t.at;
            allDay = false;
        } else if (t) {
            start = t.at;
        }
        const event = { uid: `${Date.now().toString(36)}-${Math.random().toString(36).slice(2, 8)}@aether`, start, end: start + (allDay ? 864e5 : 3600000), allDay, summary: label, days: t?.days ?? [] };
        const now = own.now();
        if (now === null)
            return false;
        own.setText(Ics.add(now, event));
        load();
        return true;
    }

    function remove(uid: string): void {
        const now = own.now();
        if (now)
            own.setText(Ics.remove(now, uid));
        load();
    }

    SafeFile {
        id: own
        path: root.ownFile
    }

    // ----- read them all -----

    function load(): void {
        if (loading)
            again = true;
        else
            reader.running = loading = true;
    }
    property bool again: false

    /** Reads them unless that happened a moment ago. */
    property real loadedAt: 0
    function refresh(): void {
        if (Date.now() - loadedAt > 60000)
            load();
    }

    readonly property var links: Config.agenda.links.filter(l => /^(https|webcal):\/\//.test(l.url ?? ""))

    Process {
        id: reader
        // Each file after a line with a control character, its kind and its name
        command: ["sh", "-c", `
            own=$1 cache=$2 folders=$3; shift 3
            mkdir -p "$(dirname "$own")" "$cache"
            [ -s "$own" ] && { printf '\\036own\\tMine\\n'; cat "$own"; }
            printf '%s\\n' "$folders" | while read -r folder; do
                case $folder in "~"*) folder=$HOME\${folder#\\~} ;; esac
                [ -d "$folder" ] || continue
                find -L "$folder" -maxdepth 4 -name '*.ics' -size -20M 2>/dev/null | sort | while read -r file; do
                    case $file in "$own") continue ;; esac
                    printf '\\036file\\t%s\\n' "$file"; cat "$file"; echo
                done
            done
            while [ $# -gt 1 ]; do
                file=$cache/$(printf %s "$2" | md5sum | cut -c1-16).ics
                [ -f "$file" ] && { printf '\\036link\\t%s\\n' "$1"; cat "$file"; echo; }
                shift 2
            done`, "sh", root.ownFile, `${Paths.cache}/calendars`, Config.agenda.folders.join("\n"), ...[].concat(...root.links.map(l => [l.name || "Calendar", l.url]))]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = {};
                for (const part of text.split("\x1e").slice(1)) {
                    const line = part.indexOf("\n");
                    const [kind, name] = part.slice(0, line).split("\t");
                    // vdirsyncer keeps one file for each event: the folder is the calendar
                    const calendar = kind !== "file" ? name : name.split("/").slice(-2)[0];
                    const { events, zones } = Ics.parse(part.slice(line + 1));
                    const c = found[calendar] = found[calendar] ?? { name: calendar, own: kind === "own", events: [], zones: {} };
                    c.events.push(...events);
                    Object.assign(c.zones, zones);
                }
                root.calendars = Object.values(found).map((c, i) => Object.assign(c, { color: i }));
                root.loaded = true;
                root.loadedAt = Date.now();
                root.version++;
                root.planReminder();
                if (root.joining)
                    root.joinNow();
                if (root.links.length)
                    fetcher.running = true;
            }
        }
        onExited: {
            root.loading = false;
            if (root.again) {
                root.again = false;
                root.load();
            }
        }
    }

    Process {
        id: fetcher
        // The links, at most every few hours. Says so if there is something new.
        command: ["sh", "-c", `
            cache=$1; shift
            for url; do
                file=$cache/$(printf %s "$url" | md5sum | cut -c1-16).ics
                [ -f "$file" ] && [ -z "$(find "$file" -mmin +240)" ] && continue
                if curl -sfL --max-time 20 --max-filesize 20000000 "https://\${url#*://}" -o "$file.new" && grep -q VCALENDAR "$file.new"; then
                    if cmp -s "$file.new" "$file"; then touch "$file"; else mv "$file.new" "$file"; echo new; fi
                else
                    [ -f "$file" ] && touch "$file"
                fi
                rm -f "$file.new"
            done`, "sh", `${Paths.cache}/calendars`, ...root.links.map(l => l.url)]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.includes("new"))
                    root.load();
            }
        }
    }

    // ----- video meetings -----

    property bool joining: false

    /** Opens the meeting that is on, or that begins within half an hour. */
    function join(): void {
        joining = true;
        load();
    }

    function joinNow(): void {
        joining = false;
        const now = Date.now();
        const all = between(now, now + 30 * 60000).filter(e => e.meeting);
        // Ten minutes before the next one begins, it is the one that you mean
        const e = all.filter(e => e.start - 10 * 60000 <= now).pop() ?? all[0];
        if (e)
            Apps.openWith(e.meeting);
        else
            Indicator.say("video_call", "No video meeting now");
    }

    // ----- reminders -----

    onRemindChanged: remind ? load() : reminder.stop()
    Component.onCompleted: {
        if (remind)
            soon.start();
    }

    Timer {
        id: soon
        interval: 20000
        onTriggered: root.load()
    }

    Timer {
        // New appointments from other programs and links
        interval: 3600000
        running: root.remind
        repeat: true
        onTriggered: root.load()
    }

    property var upcoming: null
    property real told: 0               // everything up to here was announced

    function planReminder(): void {
        reminder.stop();
        if (!remind)
            return;
        const now = Date.now(), ahead = Config.agenda.remind * 60000;
        const next = between(now - 60000, now + 25 * 3600000).filter(e => !e.allDay && e.start - ahead > Math.max(told, now - 120000));
        upcoming = next[0] ?? null;
        if (upcoming) {
            reminder.interval = Math.max(100, upcoming.start - ahead - now);
            reminder.start();
        }
    }

    Timer {
        id: reminder
        onTriggered: {
            const e = root.upcoming;
            root.told = e.start - Config.agenda.remind * 60000;
            bell.createObject(root, { meeting: e.meeting, command: [`${Paths.scripts}/ring.sh`, "message", "x-office-calendar", e.summary || "Appointment",
                `${When.describe(e.start)}${e.location && !e.location.includes(e.meeting || "\n") ? `, ${e.location.split("\n")[0]}` : ""}`, ...(e.meeting ? ["join=Join"] : [])] });
            root.planReminder();
        }
    }

    Component {
        id: bell

        Process {
            property string meeting
            running: true
            stdout: StdioCollector {
                onStreamFinished: {
                    if (text.trim() === "join")
                        Apps.openWith(meeting);
                }
            }
            onExited: destroy()
        }
    }
}

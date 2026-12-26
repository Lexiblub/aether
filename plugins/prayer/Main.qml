import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.services
import qs.utils
import "times.js" as Times

/** Calculates the times once a day, and then sleeps until the next one. */
Scope {
    id: root

    // The place is the one of the weather, unless you give another one: "52.52, 13.4"
    readonly property var place: {
        const own = `${Plugins.option("prayer", "place", "")}`.split(",").map(n => parseFloat(n));
        const [latitude, longitude] = own.length === 2 && !own.some(isNaN) ? own : [parseFloat(Config.weather.latitude), parseFloat(Config.weather.longitude)];
        return isNaN(latitude) || isNaN(longitude) ? null : { latitude, longitude };
    }
    readonly property string method: Plugins.option("prayer", "method", "mwl")
    readonly property int asr: Plugins.option("prayer", "hanafi", false) ? 2 : 1
    readonly property var shifts: Plugins.option("prayer", "shift", ({}))       // { Fajr: minutes }
    readonly property int before: Plugins.option("prayer", "before", 0)

    property date day: new Date()
    function of(date: date): var {
        const found = place && Times.times(date.getFullYear(), date.getMonth() + 1, date.getDate(), place.latitude, place.longitude, method, asr);
        return found ? found.map((at, i) => ({ name: Times.names[i] === "Dhuhr" && date.getDay() === 5 ? "Jumuah" : Times.names[i], id: Times.names[i], at: at + (shifts[Times.names[i]] ?? 0) * 60000 })) : [];
    }
    readonly property var today: of(day)
    readonly property var next: {
        const later = [...today, ...of(new Date(day.getFullYear(), day.getMonth(), day.getDate() + 1))].filter(t => t.id !== "Sunrise");
        return later.find(t => t.at > now) ?? null;
    }
    readonly property var hijri: {
        const d = new Date(day.getFullYear(), day.getMonth(), day.getDate() + Plugins.option("prayer", "moon", 0));
        return Times.hijri(d.getFullYear(), d.getMonth() + 1, d.getDate());
    }
    readonly property real qibla: place ? Times.qibla(place.latitude, place.longitude) : 0
    property real now: Date.now()

    function clock(at: real): string {
        return Qt.formatTime(new Date(at), Config.bar.clock24h ? "HH:mm" : "h:mm AP");
    }

    // Wakes up for the next one, the reminder before it, and midnight. At least every ten minutes,
    // because timers stand still while the laptop sleeps
    Timer {
        id: waker
        running: root.place !== null
        interval: {
            const d = new Date(root.now), midnight = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1).getTime();
            const all = [midnight, root.next?.at ?? 0, (root.next?.at ?? 0) - root.before * 60000].filter(t => t > root.now);
            return Math.max(500, Math.min(600000, Math.min(...all) - root.now + 200));
        }
        repeat: true
        onTriggered: root.look()
    }
    function look(): void {
        const last = now, next = root.next;
        now = Date.now();
        if (new Date(now).getDate() !== day.getDate())
            day = new Date();
        if (!next)
            return;
        // Not for those that passed while the laptop slept
        const missed = now - next.at > 300000;
        if (next.at <= now && !missed)
            call(next);
        else if (before && next.at - before * 60000 > last && next.at - before * 60000 <= now && next.at > now)
            tell(`${next.name} in ${before} minutes`, `At ${clock(next.at)}`);
    }

    function call(prayer: var): void {
        if (Plugins.option("prayer", "tell", true))
            tell(prayer.name, `It is ${clock(prayer.at)}`);
        const sound = Plugins.option("prayer", "sound", "");
        if (sound && prayer.id !== "Sunrise" && !Notifs.dnd)
            player.play(sound);
    }
    function tell(title: string, text: string): void {
        teller.command = ["timeout", "10m", "notify-send", "--app-name=Prayer times", "--icon=appointment-soon-symbolic", ...(Plugins.option("prayer", "sound", "") ? ["--action=stop=Quiet"] : []), "--", title, text];
        teller.running = false;
        teller.running = true;
    }
    Process {
        id: teller
        stdout: StdioCollector {
            onStreamFinished: if (text.trim() === "stop")
                player.running = false
        }
    }
    Process {
        id: player
        function play(file: string): void {
            running = false;
            command = ["sh", "-c", 'if command -v mpv >/dev/null; then exec mpv --no-config --no-video --no-terminal -- "$1"; else exec pw-play -- "$1"; fi', "sh", Paths.expandHome(file)];
            running = true;
        }
    }
    readonly property bool calling: player.running
    function quiet(): void {
        player.running = false;
    }
    function tryIt(): void {
        player.play(Plugins.option("prayer", "sound", ""));
    }

    readonly property var actions: [
        { id: "prayer", name: "Prayer times", desc: next ? `${next.name} at ${clock(next.at)}` : "Choose your place first", symbol: "mosque", words: "salah namaz adhan islam fajr isha qibla", run: () => Visibilities.toggle("prayer", "") }
    ]
    readonly property var tiles: [
        { id: "prayer", name: "Prayer times", icon: () => "mosque", sub: () => calling ? "Click for quiet" : next ? `${next.name}, ${clock(next.at)}` : "No place yet", on: () => calling, run: () => calling ? quiet() : Visibilities.open("prayer", "") }
    ]

    LazyLoader {
        active: Visibilities.current === "prayer"
        PrayerPanel {
            main: root
        }
    }
}

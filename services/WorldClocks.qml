pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config

/** What time it is elsewhere. Asks once how far away each place is, then only calculates. */
Singleton {
    id: root

    property var offsets: ({})      // "Asia/Tokyo": minutes ahead of UTC
    property list<string> zones: [] // all there are, for the settings

    property var asked: []          // by the launcher
    readonly property var places: [...Config.time.places, ...asked.filter(z => !Config.time.places.includes(z))]

    onPlacesChanged: refresh()

    /** A place by its name, such as "new york". Null while the list of all places is on its way. */
    function find(name: string): var {
        if (!zones.length) {
            Qt.callLater(listZones);
            return null;
        }
        const plain = name.toLowerCase().replace(/[ _]+/g, " ").trim();
        const fits = zones.filter(z => z.includes("/") && cityOf(z).toLowerCase().startsWith(plain) || z.toLowerCase() === plain);
        const zone = fits.sort((a, b) => cityOf(a).length - cityOf(b).length)[0] ?? "";
        if (zone && !places.includes(zone))
            Qt.callLater(() => asked = [...asked, zone]);
        return zone;
    }

    function refresh(): void {
        if (places.length)
            asker.running = true;
    }

    function cityOf(zone: string): string {
        return zone.split("/").pop().replace(/_/g, " ");
    }

    /** { time, day: "yesterday" | "" | "tomorrow", ahead: hours } */
    function timeIn(zone: string, now): var {
        const minutes = offsets[zone];
        if (minutes === undefined)
            return { time: "–:–", day: "", ahead: 0 };
        const there = new Date(now.getTime() + (minutes + now.getTimezoneOffset()) * 60000);
        const days = Math.round((new Date(there.getFullYear(), there.getMonth(), there.getDate()) - new Date(now.getFullYear(), now.getMonth(), now.getDate())) / 864e5);
        return { time: Qt.formatTime(there, Config.bar.clock24h ? "HH:mm" : "h:mm AP"), day: days < 0 ? "yesterday" : days > 0 ? "tomorrow" : "", ahead: (minutes + now.getTimezoneOffset()) / 60 };
    }

    Process {
        id: asker
        command: ["sh", "-c", 'for zone; do printf "%s %s\n" "$zone" "$(TZ=$zone date +%z)"; done', "sh", ...root.places]
        stdout: StdioCollector {
            onStreamFinished: {
                const offsets = {};
                for (const line of text.split("\n")) {
                    const m = line.match(/^(\S+) ([+-])(\d\d)(\d\d)$/);
                    if (m)
                        offsets[m[1]] = (m[2] === "-" ? -1 : 1) * (+m[3] * 60 + +m[4]);
                }
                root.offsets = offsets;
            }
        }
    }

    function listZones(): void {
        if (!zones.length)
            lister.running = true;
    }

    Process {
        id: lister
        command: ["timedatectl", "list-timezones", "--no-pager"]
        stdout: StdioCollector {
            onStreamFinished: root.zones = text.split("\n").filter(z => z)
        }
    }
}

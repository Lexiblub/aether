pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import "../utils/Sun.js" as Sun

/**
 * Day or night? The sun's times are worked out here, without any website: for the place
 * from the weather settings, or else for the main city of your time zone.
 */
Singleton {
    id: root

    readonly property bool needed: Config.appearance.dayNight !== "off" || !["off", "always"].includes(Config.nightLight.when) || Config.wallpaper.night !== ""

    property var place: null            // [latitude, longitude]
    readonly property var sun: place ? Sun.times(clock.date, place[0], place[1]) : ({})
    readonly property bool dark: sun.night || sun.rise !== undefined && (clock.date.getTime() < sun.rise || clock.date.getTime() >= sun.set)

    /** Between two times of day such as "20:00" and "07:00". */
    function between(from: string, to: string): bool {
        const minutes = t => parseInt(t.split(":")[0]) * 60 + parseInt(t.split(":")[1] ?? "0");
        const now = clock.date.getHours() * 60 + clock.date.getMinutes(), a = minutes(from), b = minutes(to);
        return a <= b ? now >= a && now < b : now >= a || now < b;
    }

    /** Is it night? 'by' is "sun" or "times", with the hours from the settings. */
    function night(by: string): bool {
        return by === "sun" ? dark : between(Config.appearance.nightFrom, Config.appearance.dayFrom);
    }

    SystemClock {
        id: clock
        enabled: root.needed
        precision: SystemClock.Minutes
    }

    readonly property string own: Config.weather.latitude && Config.weather.longitude ? `${Config.weather.latitude} ${Config.weather.longitude}` : ""
    onOwnChanged: find()
    onNeededChanged: find()
    Component.onCompleted: find()

    function find(): void {
        if (own)
            place = own.split(" ").map(parseFloat);
        else if (needed)
            zone.running = true;
    }

    Process {
        id: zone
        command: ["sh", "-c", `zone=\${TZ:-$(readlink -f /etc/localtime)}; zone=\${zone#:}; awk -F '\\t' -v z="\${zone##*zoneinfo/}" '$3 == z { print $2; exit }' /usr/share/zoneinfo/zone.tab`]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = Sun.place(text.trim());
                if (found && !root.own)
                    root.place = found;
            }
        }
    }
}

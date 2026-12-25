pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config

/**
 * Weather via Open-Meteo: keyless, and only ever called when the user has
 * enabled it AND entered coordinates (no IP geolocation, by design).
 */
Singleton {
    id: root

    readonly property bool ready: Config.weather.enabled
        && Config.weather.latitude.length > 0 && Config.weather.longitude.length > 0

    property real temperature: 0
    property int code: -1
    property real humidity: 0
    property real wind: 0
    property real feels: 0
    property bool loaded: false
    property bool isDay: true
    property var hours: []        // { at, temp, code, rain (percent), day }
    property var days: []         // { at, code, max, min, rain, sunrise, sunset }
    property real loadedAt: 0
    property var quarters: []     // rain in the next two hours: { at, mm }

    // The air: { index, europe: which scale, dust (PM2.5), uv, pollen: [{ name, level: 1 to 3 }] }, or null
    property var air: null
    readonly property string airText: !air ? "" : ["Very good", "Good", "Moderate", "Poor", "Very poor", "Harmful"][airLevel]
    readonly property int airLevel: !air ? 0 : (air.europe ? [20, 40, 60, 80, 100] : [25, 50, 100, 150, 200]).filter(limit => air.index > limit).length
    readonly property string uvText: !air ? "" : air.uv < 3 ? "low" : air.uv < 6 ? "moderate" : air.uv < 8 ? "high" : "very high"

    // "Rain from 15:30", "Dry from 16:15" or ""
    readonly property string rainSoon: {
        if (!quarters.length)
            return "";
        const wet = quarters[0].mm >= 0.1;
        const change = quarters.find(q => (q.mm >= 0.1) !== wet);
        return change ? `${wet ? "Dry" : code >= 71 && code <= 77 ? "Snow" : "Rain"} from ${Qt.formatTime(new Date(change.at), "HH:mm")}` : "";
    }
    property real warnedAt: 0

    property var searchResults: []

    readonly property string description: codeInfo(code)[0]
    readonly property string icon: iconFor(code, isDay)
    readonly property string unit: Config.weather.fahrenheit ? "°F" : "°C"

    onReadyChanged: {
        loaded = false;
        air = null;
        if (ready)
            fetch();
    }

    function fetch(): void {
        fetchProc.running = true;
        if (Config.weather.air)
            airProc.running = true;
        else
            air = null;
    }
    Connections {
        target: Config.weather
        function onAirChanged(): void {
            if (root.ready)
                root.fetch();
        }
    }

    Timer {
        interval: 30 * 60 * 1000
        running: root.ready
        repeat: true
        onTriggered: root.fetch()
    }

    Process {
        id: fetchProc
        command: ["curl", "-sf", "--max-time", "10",
            `https://api.open-meteo.com/v1/forecast?latitude=${encodeURIComponent(Config.weather.latitude)}&longitude=${encodeURIComponent(Config.weather.longitude)}&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,is_day&hourly=temperature_2m,weather_code,precipitation_probability,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset&minutely_15=precipitation&forecast_minutely_15=9&timeformat=unixtime&timezone=auto&forecast_days=7&temperature_unit=${Config.weather.fahrenheit ? "fahrenheit" : "celsius"}`]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const answer = JSON.parse(text);
                    const cur = answer.current, h = answer.hourly, d = answer.daily;
                    root.temperature = cur.temperature_2m;
                    root.code = cur.weather_code;
                    root.humidity = cur.relative_humidity_2m;
                    root.wind = cur.wind_speed_10m;
                    root.feels = cur.apparent_temperature;
                    root.isDay = cur.is_day === 1;
                    root.hours = h.time.map((t, i) => ({ at: t * 1000, temp: h.temperature_2m[i], code: h.weather_code[i], rain: h.precipitation_probability[i] ?? 0, day: h.is_day[i] === 1 }));
                    // Days are given as their midnight there
                    root.days = d.time.map((t, i) => ({ at: (t + answer.utc_offset_seconds) * 1000, code: d.weather_code[i], max: d.temperature_2m_max[i], min: d.temperature_2m_min[i], rain: d.precipitation_probability_max[i] ?? 0,
                        sunrise: d.sunrise[i] * 1000, sunset: d.sunset[i] * 1000 }));
                    root.quarters = (answer.minutely_15?.time ?? []).map((t, i) => ({ at: t * 1000, mm: answer.minutely_15.precipitation[i] ?? 0 })).filter(q => q.at > Date.now() - 900000);
                    root.loadedAt = Date.now();
                    root.loaded = true;
                    root.warn();
                } catch (e) {
                    console.warn("aether: weather parse failed");
                }
            }
        }
    }

    /** Says that rain is coming, at most once in three hours. */
    function warn(): void {
        if (!Config.weather.warn || !quarters.length || quarters[0].mm >= 0.1 || !rainSoon || Date.now() - warnedAt < 3 * 3600000)
            return;
        warnedAt = Date.now();
        Quickshell.execDetached(["notify-send", "--app-name=Weather", "--icon=weather-showers", "--", rainSoon, Config.weather.locationName]);
    }

    Process {
        id: airProc
        command: ["curl", "-sf", "--max-time", "10",
            `https://air-quality-api.open-meteo.com/v1/air-quality?latitude=${encodeURIComponent(Config.weather.latitude)}&longitude=${encodeURIComponent(Config.weather.longitude)}&current=european_aqi,us_aqi,pm2_5,uv_index,alder_pollen,birch_pollen,grass_pollen,mugwort_pollen,olive_pollen,ragweed_pollen`]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const now = JSON.parse(text).current;
                    // Grains in a cubic metre: from the first number on it is medium, from the second on a lot
                    const limits = { alder: [10, 100], birch: [10, 100], grass: [5, 30], mugwort: [2, 6], olive: [50, 200], ragweed: [5, 10] };
                    const lat = +Config.weather.latitude, lon = +Config.weather.longitude;
                    const europe = lat > 34 && lat < 72 && lon > -25 && lon < 45;       // they have a scale of their own
                    root.air = {
                        index: Math.round((europe ? now.european_aqi : now.us_aqi) ?? 0), europe, dust: now.pm2_5 ?? 0, uv: Math.round(now.uv_index ?? 0),
                        pollen: Object.keys(limits).map(name => {
                            const n = now[`${name}_pollen`] ?? 0, [medium, high] = limits[name];
                            return { name, level: n > high ? 3 : n > medium ? 2 : n >= 1 ? 1 : 0 };
                        }).filter(p => p.level).sort((a, b) => b.level - a.level)
                    };
                } catch (e) {
                    root.air = null;
                }
            }
        }
    }

    /** Location search for the settings app (Open-Meteo geocoding). */
    function search(query: string): void {
        if (!query)
            return;
        searchProc.command = ["curl", "-sf", "--max-time", "10",
            `https://geocoding-api.open-meteo.com/v1/search?count=5&name=${encodeURIComponent(query)}`];
        searchProc.running = true;
    }

    Process {
        id: searchProc
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.searchResults = (JSON.parse(text).results ?? []).map(r => ({
                        name: `${r.name}${r.admin1 ? ", " + r.admin1 : ""}, ${r.country ?? ""}`,
                        latitude: String(r.latitude),
                        longitude: String(r.longitude)
                    }));
                } catch (e) {
                    root.searchResults = [];
                }
            }
        }
    }

    function iconFor(c: int, day: bool): string {
        const icon = codeInfo(c)[1];
        return day ? icon : ({ clear_day: "bedtime", partly_cloudy_day: "partly_cloudy_night" })[icon] ?? icon;
    }

    function codeInfo(c: int): list<string> {
        if (c === 0) return ["Clear sky", "clear_day"];
        if (c <= 2) return ["Partly cloudy", "partly_cloudy_day"];
        if (c === 3) return ["Overcast", "cloud"];
        if (c <= 48) return ["Fog", "foggy"];
        if (c <= 57) return ["Drizzle", "rainy_light"];
        if (c <= 67) return ["Rain", "rainy"];
        if (c <= 77) return ["Snow", "weather_snowy"];
        if (c <= 82) return ["Rain showers", "rainy_heavy"];
        if (c <= 86) return ["Snow showers", "weather_snowy"];
        if (c <= 99) return ["Thunderstorm", "thunderstorm"];
        return ["—", "cloud_off"];
    }
}

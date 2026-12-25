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
    property list<var> hours: []        // { at, temp, code, rain (percent), day }
    property list<var> days: []         // { at, code, max, min, rain, sunrise, sunset }
    property real loadedAt: 0

    property list<var> searchResults: []

    readonly property string description: codeInfo(code)[0]
    readonly property string icon: iconFor(code, isDay)
    readonly property string unit: Config.weather.fahrenheit ? "°F" : "°C"

    onReadyChanged: {
        loaded = false;
        if (ready)
            fetchProc.running = true;
    }

    Timer {
        interval: 30 * 60 * 1000
        running: root.ready
        repeat: true
        onTriggered: fetchProc.running = true
    }

    Process {
        id: fetchProc
        command: ["curl", "-sf", "--max-time", "10",
            `https://api.open-meteo.com/v1/forecast?latitude=${encodeURIComponent(Config.weather.latitude)}&longitude=${encodeURIComponent(Config.weather.longitude)}&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,is_day&hourly=temperature_2m,weather_code,precipitation_probability,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset&timeformat=unixtime&timezone=auto&forecast_days=7&temperature_unit=${Config.weather.fahrenheit ? "fahrenheit" : "celsius"}`]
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
                    root.loadedAt = Date.now();
                    root.loaded = true;
                } catch (e) {
                    console.warn("aether: weather parse failed");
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

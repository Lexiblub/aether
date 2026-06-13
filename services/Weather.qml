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
    property bool loaded: false

    property list<var> searchResults: []

    readonly property string description: codeInfo(code)[0]
    readonly property string icon: codeInfo(code)[1]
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
            `https://api.open-meteo.com/v1/forecast?latitude=${encodeURIComponent(Config.weather.latitude)}&longitude=${encodeURIComponent(Config.weather.longitude)}&current=temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m&temperature_unit=${Config.weather.fahrenheit ? "fahrenheit" : "celsius"}`]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const cur = JSON.parse(text).current;
                    root.temperature = cur.temperature_2m;
                    root.code = cur.weather_code;
                    root.humidity = cur.relative_humidity_2m;
                    root.wind = cur.wind_speed_10m;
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

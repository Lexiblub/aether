pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.utils

/**
 * Single source of truth for user configuration.
 * Backed by ~/.config/aether/config.json — watched for external edits
 * (hot-reload) and written back when the settings app changes a value.
 */
Singleton {
    id: root

    property alias appearance: appearanceJson
    property alias bar: barJson
    property alias launcher: launcherJson
    property alias apps: appsJson
    property alias notifs: notifsJson
    property alias osd: osdJson
    property alias wallpaper: wallpaperJson
    property alias weather: weatherJson
    property alias ai: aiJson
    property alias clipboard: clipboardJson
    property alias lock: lockJson
    property alias session: sessionJson
    property alias security: securityJson
    property alias power: powerJson
    property alias keyboardLight: keyboardLightJson
    property alias rotation: rotationJson

    function save(): void {
        view.writeAdapter();
    }

    FileView {
        id: view

        path: `${Paths.config}/config.json`
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: err => {
            // First run without installer: create the file from defaults.
            if (err === FileViewError.FileNotFound)
                writeAdapter();
        }

        adapter: JsonAdapter {
            property JsonObject appearance: JsonObject {
                id: appearanceJson
                property string scheme: "catppuccin-mocha" // preset name or "dynamic"
                property bool darkMode: true
                property real rounding: 1.0               // global radius multiplier
                property real spacing: 1.0                // global gap multiplier
                property real fontScale: 1.0
                property real animationSpeed: 1.0         // 0 disables animations
                property real panelOpacity: 0.85
                property string fontFamily: "Inter"
                property string monoFontFamily: "JetBrainsMono Nerd Font"
            }

            property JsonObject bar: JsonObject {
                id: barJson
                property string position: "left"          // left | right | top | bottom
                property bool floating: false
                property int size: 44
                property bool showWorkspaces: true
                property int workspaceCount: 5
                property bool showActiveWindow: true
                property bool showMedia: true
                property bool showTray: true
                property bool showClock: true
                property bool clock24h: true
                property bool showStatusIcons: true
                property bool showBattery: true
            }

            property JsonObject launcher: JsonObject {
                id: launcherJson
                property int maxResults: 8
                property bool showActions: true
                property real width: 560
                property bool showModes: true             // the row of modes below the search field
                property bool insert: true                // paste emoji, snippets and old copies at once
                property bool currency: false             // privacy: opt-in network call, once a day
                property string searchUrl: "https://duckduckgo.com/?q="
                property list<var> snippets: []           // { name, text }
            }

            property JsonObject apps: JsonObject {
                id: appsJson
                property list<string> pinned: []          // first in the launcher, and in the dock
                property string terminal: ""              // "" = the first one found
            }

            property JsonObject notifs: JsonObject {
                id: notifsJson
                property int popupTimeout: 5000
                property bool actionOnClick: true
                property int maxVisible: 4
            }

            property JsonObject osd: JsonObject {
                id: osdJson
                property int timeout: 1500
            }

            property JsonObject wallpaper: JsonObject {
                id: wallpaperJson
                property string directory: "~/Pictures/Wallpapers"
            }

            property JsonObject weather: JsonObject {
                id: weatherJson
                property bool enabled: false              // privacy: opt-in network call
                property string locationName: ""
                property string latitude: ""
                property string longitude: ""
                property bool fahrenheit: false
            }

            property JsonObject ai: JsonObject {
                id: aiJson
                property bool enabled: false              // privacy: opt-in
                property string provider: "ollama"        // ollama | anthropic | openai
                property string ollamaUrl: "http://127.0.0.1:11434"
                property string ollamaModel: "llama3.2"
                property string anthropicModel: "claude-opus-4-8"
                property string openaiModel: "gpt-4o-mini"
                property string systemPrompt: "You are a concise, helpful desktop assistant. Prefer short answers."
            }

            property JsonObject clipboard: JsonObject {
                id: clipboardJson
                property int maxItems: 200
            }

            property JsonObject lock: JsonObject {
                id: lockJson
                property bool showClock: true
                property bool blurWallpaper: true
            }

            property JsonObject session: JsonObject {
                id: sessionJson
                property bool confirmActions: true
                property string logoutCommand: ""         // "" = ask Hyprland to exit
            }

            property JsonObject security: JsonObject {
                id: securityJson
                // Visible notification on every capture. On by default; turning it
                // off is an explicit, logged choice in the settings app.
                property bool lockBeforeSuspend: true
            }

            property JsonObject power: JsonObject {
                id: powerJson
                property bool saverOnBattery: true        // power-saver profile while unplugged
                property bool lowBatteryWarnings: true    // at 20, 10 and 5 %
                // Minutes without input. 0 = never.
                property int lockAfter: 5
                property int screenOffAfter: 6
                property int sleepAfterOnBattery: 10
                property int sleepAfterPluggedIn: 30
            }

            property JsonObject keyboardLight: JsonObject {
                id: keyboardLightJson
                property int offAfter: 60                 // seconds without input, 0 = never
            }

            property JsonObject rotation: JsonObject {
                id: rotationJson
                property bool auto: true                  // follow the tilt sensor
                property string output: ""                // "" = the laptop's own screen
            }
        }
    }
}

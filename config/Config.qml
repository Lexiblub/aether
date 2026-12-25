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
    property alias controlcenter: controlcenterJson
    property alias launcher: launcherJson
    property alias apps: appsJson
    property alias windows: windowsJson
    property alias dock: dockJson
    property alias corners: cornersJson
    property alias notifs: notifsJson
    property alias sound: soundJson
    property alias media: mediaJson
    property alias time: timeJson
    property alias agenda: agendaJson
    property alias todo: todoJson
    property alias notes: notesJson
    property alias updates: updatesJson
    property alias osd: osdJson
    property alias wallpaper: wallpaperJson
    property alias weather: weatherJson
    property alias ai: aiJson
    property alias speech: speechJson
    property alias clipboard: clipboardJson
    property alias lock: lockJson
    property alias session: sessionJson
    property alias security: securityJson
    property alias input: inputJson
    property alias desktop: desktopJson
    property alias nightLight: nightLightJson
    property alias filters: filtersJson
    property alias network: networkJson
    property alias drives: drivesJson
    property alias capture: captureJson
    property alias power: powerJson
    property alias screenKeyboard: screenKeyboardJson
    property alias touch: touchJson
    property alias plugins: pluginsJson
    property alias hooks: hooksJson
    property alias modes: modesJson
    property alias keyboardLight: keyboardLightJson
    property alias rotation: rotationJson

    /** At once instead of a moment later. */
    function save(): void {
        view.save();
    }

    // ----- for 'aether get', 'aether set' and 'aether reset <option>' -----

    /** One option, a group, or all of them. The answer starts with '=', or with '!' if it is a problem. */
    function look(name: string): string {
        const all = view.values(), value = all[name];
        if (value !== undefined)
            return `=${typeof JSON.parse(value) === "string" ? JSON.parse(value) : value}`;
        const some = Object.keys(all).filter(path => !name || path.startsWith(`${name}.`));
        if (!some.length)
            return unknown(name, all);
        const nested = view.nested(some, all);
        return `=${JSON.stringify(name ? nested[name] : nested, null, 4)}`;
    }

    function unknown(name: string, all): string {
        const last = name.split(".").pop().toLowerCase();
        const near = last ? Object.keys(all).filter(path => path.toLowerCase().includes(last)).slice(0, 4) : [];
        return `!There is no option '${name}'. ${near.length ? `Did you mean ${near.join(", ")}?` : "'aether get' shows them all."}`;
    }

    /** Changes one. The text has to fit the kind of the option. */
    function put(name: string, text: string): string {
        const usual = view.usual[name];
        if (usual === undefined)
            return unknown(name, view.usual);
        const kind = JSON.parse(usual), now = JSON.parse(view.values()[name]);
        let value = text;
        if (view.hold)
            return "!There is a typing mistake in config.json, so nothing can be saved. 'aether doctor' shows the line.";
        if (typeof kind === "boolean") {
            if (!/^(true|false|on|off|yes|no|toggle)$/.test(text))
                return `!'${name}' is true or false. 'toggle' changes it to the other one.`;
            value = text === "toggle" ? !now : /^(true|on|yes)$/.test(text);
        } else if (typeof kind === "number") {
            value = Number(text);
            if (!text.trim() || !isFinite(value))
                return `!'${name}' is a number, such as ${usual}.`;
        } else if (typeof kind !== "string") {
            try {
                value = JSON.parse(text);
            } catch (e) {
                value = null;
            }
            if (value === null || typeof value !== "object" || Array.isArray(value) !== Array.isArray(kind))
                return `!'${name}' needs ${Array.isArray(kind) ? "a list, such as [\"one\", \"two\"]" : "something like {\"one\": 1}"}.`;
        }
        view.put(name, value);
        return "=";
    }

    /** Back to the default. Works for a whole group, too. */
    function forget(name: string): string {
        const some = Object.keys(view.usual).filter(path => path === name || path.startsWith(`${name}.`));
        if (!some.length)
            return unknown(name, view.usual);
        const now = view.values();
        for (const path of some)
            if (now[path] !== view.usual[path])
                view.put(path, JSON.parse(view.usual[path]));
        return "=";
    }

    Timer {
        id: complain
        interval: 3000
        onTriggered: Quickshell.execDetached(["notify-send", "--app-name=Aether", "--icon=dialog-warning", "--urgency=critical",
            "A typing mistake in config.json", "Changes in the settings are not saved until it is repaired. Run aether doctor to see the line."])
    }

    OptionsFile {
        id: view

        path: `${Paths.config}/config.json`
        watchChanges: true
        onlyChanges: true

        // With a typing mistake in the file nothing gets saved, or the rest of it would be lost
        onLoaded: {
            try {
                JSON.parse(text());
                hold = false;
            } catch (e) {
                hold = true;
            }
        }
        onHoldChanged: complain.running = hold
        onLoadFailed: err => {
            // First run without installer: create the file from defaults.
            if (err === FileViewError.FileNotFound)
                save();
        }

        adapter: JsonAdapter {
            property JsonObject appearance: JsonObject {
                id: appearanceJson
                property string scheme: "catppuccin-mocha" // preset name or "dynamic"
                property bool darkMode: true
                property string dayNight: "off"           // light by day and dark at night: off | sun | times
                property string dayFrom: "07:00"          // for "times"
                property string nightFrom: "20:00"
                property string partner: ""               // the theme for the other half of the day, "" = the one that belongs to it
                property string style: "tonal-spot"       // how matugen makes colors, see Schemes.styles
                property real contrast: 0                 // -1 to 1
                property string color: "#8b7cf6"          // for the scheme "color"
                property int screenCorners: 0             // round corners of the screen, in pixels
                property real rounding: 1.0               // global radius multiplier
                property real spacing: 1.0                // global gap multiplier
                property real fontScale: 1.0
                property real animationSpeed: 1.0         // 0 disables animations
                property real panelOpacity: 0.85
                property string fontFamily: "Inter"
                property string monoFontFamily: "JetBrainsMono Nerd Font"
                property string iconTheme: ""             // "" = the one of the system
                property string cursorTheme: ""
                property int cursorSize: 24
                property list<string> apps: []            // programs that get the colors, too: see services/AppThemes.qml
                property list<var> templates: []          // { from, to, run }: your own files with {{primary}} and so on
            }

            property JsonObject bar: JsonObject {
                id: barJson
                property string position: "left"          // left | right | top | bottom
                property bool floating: false
                property bool islands: false              // three separate pieces instead of one
                property string hide: "never"             // never | always (until the pointer touches the edge)
                property int size: 44
                property list<string> screens: []         // names such as "eDP-1", none = on every screen
                // What is where, see services/BarModules.qml for all of them
                property list<string> start: ["launcher", "workspaces"]
                property list<string> center: ["window"]
                property list<string> end: ["submap", "privacy", "recording", "timers", "updates", "drives", "media", "tray", "touch", "keyboard", "status", "clock", "power"]
                property list<var> buttons: []            // your own: { name, icon, command, right, text, every }
                property string workspaceStyle: "dots"    // dots | numbers | icons
                property bool showDate: false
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

            property JsonObject controlcenter: JsonObject {
                id: controlcenterJson
                // Which tiles, in this order. See services/Tiles.qml, or the pencil in the control center
                property list<string> tiles: ["wifi", "bluetooth", "dnd", "keepAwake", "nightLight", "darkMode", "autoRotate", "gameMode"]
                // The parts below them, in this order: sliders, battery, media, weather, stats, notifications
                property list<string> cards: ["sliders", "battery", "media", "weather", "stats", "notifications"]
            }

            property JsonObject launcher: JsonObject {
                id: launcherJson
                property int maxResults: 8
                property bool showActions: true
                property real width: 560
                property bool showModes: true             // the row of modes below the search field
                property bool preview: true               // what is in a file, while you search for files
                property bool insert: true                // paste emoji, snippets and old copies at once
                property bool currency: false             // privacy: opt-in network call, once a day
                property string searchUrl: "https://duckduckgo.com/?q="
                property bool superKey: false             // the Super key alone opens it
                property list<var> snippets: []           // { name, text }
            }

            property JsonObject apps: JsonObject {
                id: appsJson
                property list<string> pinned: []          // first in the launcher, and in the dock
                property list<string> hidden: []          // not in the launcher at all
                property list<string> fast: []            // always with the fast graphics card, on laptops with two
                property string terminal: ""              // "" = the first one found
                property bool restore: false              // open the windows from last time after the login
                property bool autostart: false            // start the programs in ~/.config/autostart, as other desktops do
            }

            property JsonObject windows: JsonObject {
                id: windowsJson
                property bool switcherPictures: true      // Alt + Tab shows what is in the windows
                property bool overviewLive: false         // moving pictures in the overview. Costs battery
                property real dropdownHeight: 0.5         // the terminal that drops down, part of the screen
                property list<var> scratchpads: []        // { name, command }
                property bool lidOff: true                // the laptop's own screen, when the lid closes and there is another one
                property bool ownWorkspaces: false        // each screen has workspaces 1 to 10 of its own
                property bool smartGaps: false            // no gaps, border and round corners around a window that is alone
                property list<var> arrangements: []       // { name, windows }: apps that open together, each in its place
            }

            property JsonObject dock: JsonObject {
                id: dockJson
                property bool enabled: false
                property string position: "bottom"        // bottom | left | right | top
                property string hide: "windows"           // never | windows (when there are some) | always
                property int iconSize: 46
                property bool launcher: true
                property bool badges: true                // unread notifications
            }

            property JsonObject corners: JsonObject {
                id: cornersJson
                // An action for each corner of the screen, see 'aether actions'. "" = nothing
                property string topLeft: ""
                property string topRight: ""
                property string bottomLeft: ""
                property string bottomRight: ""
            }

            property JsonObject notifs: JsonObject {
                id: notifsJson
                property int popupTimeout: 5000
                property bool actionOnClick: true
                property int maxVisible: 4
                property string position: "top-right"     // top-left | top | top-right | bottom-left | bottom | bottom-right
                property bool group: true                 // by app, in the control center
                property int past: 30                     // remembered after they are gone, until you log out. 0 = none
                property string sound: ""                 // "" = silent, "default" or a sound file
                property bool flash: false                // the edge of the screen lights up, too
                property bool quietHours: false
                property string quietFrom: "22:00"
                property string quietTo: "07:00"
                property bool quietWhileSharing: true     // no popups while others see your screen
                property bool quietInFullscreen: false
                property list<var> rules: []              // { app, show: quiet | never, sound: false }
            }

            property JsonObject sound: JsonObject {
                id: soundJson
                property int step: 5                      // percent, for the volume keys
                property bool boost: false                // up to 150 %
                property bool equalizer: false
                property list<real> bands: []             // ten numbers from -12 to 12, see services/SoundEffects.qml
                property string headphones: ""            // a file with a profile for them, as AutoEq writes it. Instead of the bands
                property bool cleanMicrophone: false      // takes out the noise around you, with noise-suppression-for-voice
                property bool pushToTalk: false           // the microphone is off, except while you hold the key for "talk"
            }

            property JsonObject media: JsonObject {
                id: mediaJson
                property bool lyrics: false               // privacy: opt-in, asks lrclib.net for each song
            }

            property JsonObject time: JsonObject {
                id: timeJson
                property string sound: "alarm"            // of timers and alarms: "" = silent, or a sound file
                property int snooze: 5                    // minutes
                property int work: 25                     // pomodoro, in minutes
                property int rest: 5
                property int longRest: 15
                property bool pomodoroQuiet: true         // do not disturb while you focus
                property list<string> places: []          // world clocks: "Asia/Tokyo"
                property int breakEvery: 0                // minutes until you should look away, 0 = never
                property bool screenTime: false           // privacy: opt-in, how long you use which app
            }

            property JsonObject agenda: JsonObject {
                id: agendaJson
                property int remind: 10                   // minutes before an appointment, 0 = no reminders
                property list<string> folders: ["~/.local/share/vdirsyncer", "~/.calendars", "~/.local/share/khal/calendars"]
                property list<var> links: []              // privacy: opt-in, asks these addresses: { name, url }
                property int weekStart: 1                 // 0 = Sunday, 1 = Monday, 6 = Saturday
                property bool weekNumbers: false
            }

            property JsonObject todo: JsonObject {
                id: todoJson
                property string file: "~/.local/share/aether-data/todo.md"
            }

            property JsonObject notes: JsonObject {
                id: notesJson
                property string folder: "~/Documents/Notes"
            }

            property JsonObject updates: JsonObject {
                id: updatesJson
                property bool check: false                // privacy: opt-in, asks the package servers
                property int every: 6                     // hours
                property bool news: true                  // from archlinux.org, if there is something to know before an update
                property int tell: 25                     // a notification from this many on, 0 = never
                property bool snapshot: true              // of the system before an update, if snapper or Timeshift is set up
            }

            property JsonObject osd: JsonObject {
                id: osdJson
                property int timeout: 1500
                property bool capsLock: true              // says so when Caps Lock goes on or off
                property bool workspace: false            // the number of the workspace when you change it
            }

            property JsonObject wallpaper: JsonObject {
                id: wallpaperJson
                property string directory: "~/Pictures/Wallpapers"
                property real dim: 0                      // darker, 0 to 0.8
                property string fit: "crop"               // crop | fit | stretch | center | tile
                property string change: "grow"            // grow | fade | wipe | slide | none
                property int every: 0                     // minutes until the next one, 0 = never
                property bool random: true                // or one after the other
                property string night: ""                 // another picture at night
                property bool videoOnBattery: false
                property bool online: false               // look for pictures on Wallhaven and Bing
                property bool daily: false                // Bing's picture of the day, every day
            }

            property JsonObject desktop: JsonObject {
                id: desktopJson
                property bool icons: false                // the files of ~/Desktop
                property list<var> widgets: []            // { type, x, y, size, card, style, screen }, see services/Widgets.qml
            }

            property JsonObject nightLight: JsonObject {
                id: nightLightJson
                property string when: "off"               // off | always | sun | times (from appearance.nightFrom to dayFrom)
                property int temperature: 4200            // Kelvin, 6500 = as it is
            }

            property JsonObject filters: JsonObject {
                id: filtersJson
                property real gray: 0                     // 0 to 1
                property bool invert: false
                property string blind: ""                 // protan | deutan | tritan
                property real soft: 0                     // makes white less bright, 0 to 1
            }

            property JsonObject weather: JsonObject {
                id: weatherJson
                property bool enabled: false              // privacy: opt-in network call
                property string locationName: ""
                property string latitude: ""
                property string longitude: ""
                property bool fahrenheit: false
                property bool air: true                   // the quality of the air, pollen, and how strong the sun is
                property bool warn: false                 // a notification when rain is coming
            }

            property JsonObject ai: JsonObject {
                id: aiJson
                property bool enabled: false              // privacy: opt-in
                property string provider: "ollama"        // ollama | anthropic | openai
                property string ollamaUrl: "http://127.0.0.1:11434"
                property string ollamaModel: "llama3.2"
                property string anthropicModel: "claude-opus-4-8"
                property string openaiUrl: "https://api.openai.com/v1"      // or any server that speaks like it
                property string openaiModel: "gpt-4o-mini"
                property string systemPrompt: "You are a concise, helpful desktop assistant. Prefer short answers."
                property var questions: []                // of your own, about selected text: { name, ask }
            }

            property JsonObject speech: JsonObject {
                id: speechJson
                property int speed: 175                   // words in a minute
                property string language: ""              // such as "de", "" = the program decides
                property string command: ""               // one of your own, which gets the text as its input
            }

            property JsonObject clipboard: JsonObject {
                id: clipboardJson
                property int maxItems: 200
            }

            property JsonObject lock: JsonObject {
                id: lockJson
                property bool showClock: true
                property bool blurWallpaper: true
                property bool media: true                 // what plays, with its buttons
                property bool status: true                // battery, network and how many notifications wait
                property bool power: true                 // sleep, restart and shut down
                property bool fingerprint: false          // next to the password, with fprintd
                property string leash: ""                 // locks when this Bluetooth device goes away, by its address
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
                property bool passwordDialog: true        // ask when a program needs more rights (polkit)
            }

            property JsonObject input: JsonObject {
                id: inputJson
                property bool gestures: true              // with three and four fingers on the touchpad
                property bool layoutPerWindow: false      // each window remembers its keyboard layout
                property bool touchpadOffWithMouse: false // while a mouse is connected
            }

            property JsonObject network: JsonObject {
                id: networkJson
                property bool portal: true                // say so when a network wants a login, as in hotels
                property string hotspotName: ""           // "" = the name of this laptop
                property bool count: false                // privacy: opt-in, writes down how much data each network used
                property int limit: 0                     // GB a month on a limited network when to say so, 0 = never
                property string vpn: ""                   // the VPN that switches itself on: its UUID, or tailscale, mullvad, warp-cli, nordvpn
                property list<string> trusted: []         // but not in these networks: names of Wi-Fis, or "Cable"
            }

            property JsonObject drives: JsonObject {
                id: drivesJson
                property bool watch: true                 // USB sticks, cards and disks
                property bool tell: true                  // a notification for a new one
                property bool automount: false            // make them readable at once
                property int lowSpace: 5                  // GiB left on the disk when to warn, 0 = never
                property bool health: true                // warns when a disk says that it may fail
            }

            property JsonObject capture: JsonObject {
                id: captureJson
                property string folder: "~/Pictures/Screenshots"
                property string videos: "~/Videos/Recordings"
                property bool copy: true                // to the clipboard as well
                property bool edit: false               // open the editor right away
                property bool pointer: false            // on pictures
                property string languages: ""           // for reading text, such as "eng+deu"; "" = all installed
                property string colorFormat: "hex"      // hex | bare | rgb | hsl
                property bool sound: false              // record what you hear
                property bool microphone: false
                property bool gif: false
                property int frames: 30                 // per second
                property int replay: 0                  // seconds to keep all the time, 0 = off (needs gpu-screen-recorder)
                property bool lightWithCamera: false    // the light around the screen comes on with the camera
                property int lightWarmth: 4500          // kelvin: 3000 like a lamp, 6500 like the sky
                property int lightWidth: 120
            }

            property JsonObject power: JsonObject {
                id: powerJson
                property bool saverOnBattery: true        // power-saver profile while unplugged
                property bool fewerEffects: false         // no blur and shadows while unplugged
                property bool lowBatteryWarnings: true    // at 20, 10 and 5 %
                // Minutes without input. 0 = never.
                property int lockAfter: 5
                property int screenOffAfter: 6
                property int sleepAfterOnBattery: 10
                property int sleepAfterPluggedIn: 30
                property bool autoBrightness: false       // as bright as the room, with a light sensor
                property string button: "menu"            // the power button: menu | sleep | system (what systemd does)
            }

            property JsonObject screenKeyboard: JsonObject {
                id: screenKeyboardJson
                property real size: 1.0
                property bool push: true                  // windows make room for it
                property bool auto: true                  // comes by itself for text fields of the shell, in tablet mode
            }

            property JsonObject touch: JsonObject {
                id: touchJson
                property string edges: "tablet"           // swipes from the edges: never | tablet (only in tablet mode) | always
                property string fromLeft: "launcher"      // an action for each edge, "" = nothing
                property string fromRight: "controlcenter"
                property string fromTop: "dashboard"
                property string fromBottom: "keyboard"
            }

            property JsonObject plugins: JsonObject {
                id: pluginsJson
                property list<string> on: []              // extensions that you switched on, see services/Plugins.qml
                property var options: ({})                // what they remember
            }
            property JsonObject hooks: JsonObject {
                id: hooksJson
                property list<var> commands: []           // { event, command }: for when something happens, see services/Hooks.qml
            }
            property JsonObject modes: JsonObject {
                id: modesJson
                // { name, symbol, does: { quiet: true, volume: 30 }, when: { from, to, days, wifi, screens, plugged, app } }, see services/OwnModes.qml
                property list<var> list: []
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

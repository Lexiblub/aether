pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils
import "../utils/Fuzzy.js" as Fuzzy

/**
 * The pages of the settings app, and a search over every option on them. The options are
 * read from the source of the pages, so a new one is found without adding it anywhere.
 */
Singleton {
    id: root

    // One with a "group" starts a new part of the list
    readonly property var pages: [
        { group: "Look", id: "appearance", icon: "palette", label: "Appearance", words: "theme colors scheme dark light night light blue light day corners", file: "AppearancePage.qml" },
        { id: "wallpaper", icon: "wallpaper", label: "Wallpaper", words: "background picture slideshow video bing wallhaven widgets desktop icons", file: "WallpaperPage.qml" },
        { id: "style", icon: "blur_on", label: "Window style", words: "gaps border blur glass animations shadow rounding opacity", file: "WindowStylePage.qml" },
        { id: "fonts", icon: "match_case", label: "Fonts, pointer and icons", words: "cursor theme size text scaling", file: "FontsPage.qml" },
        { id: "access", icon: "accessibility_new", label: "Accessibility", words: "color blind invert gray contrast zoom magnifier mono large pointer motion read aloud speak voice speech", file: "AccessibilityPage.qml" },
        { group: "Desktop", id: "bar", icon: "space_dashboard", label: "Bar", words: "panel taskbar status tray", file: "BarPage.qml" },
        { id: "windows", icon: "select_window_2", label: "Windows and dock", words: "overview switcher corners scratchpad rules workspaces monitor gaps alone arrangement project session", file: "WindowsPage.qml" },
        { id: "modes", icon: "tune", label: "Modes", words: "work evening presentation focus routine automation profile schedule wifi", file: "ModesPage.qml" },
        { id: "launcher", icon: "search", label: "Launcher", words: "snippets commands terminal currency", file: "LauncherPage.qml" },
        { id: "notifications", icon: "notifications", label: "Notifications", words: "popups do not disturb quiet hours osd", file: "NotificationsPage.qml" },
        { id: "modules", icon: "content_paste", label: "Clipboard and session", words: "history session logout modules", file: "ModulesPage.qml" },
        { group: "Laptop", id: "displays", icon: "monitor", label: "Displays", words: "screen monitor resolution scale rotation projector refresh rate hz", file: "DisplaysPage.qml" },
        { id: "input", icon: "keyboard", label: "Keyboard and touchpad", words: "mouse layout language caps lock tap natural scroll gestures devices", file: "InputPage.qml" },
        { id: "touch", icon: "touch_app", label: "Touch and tablet", words: "on-screen keyboard osk swipe edges fold rotate 2-in-1 touchscreen", file: "TouchPage.qml" },
        { id: "shortcuts", icon: "keyboard_command_key", label: "Shortcuts", words: "keys keybinds bindings hotkeys global programs", file: "ShortcutsPage.qml" },
        { id: "network", icon: "lan", label: "Network", words: "wifi vpn wireguard hotspot dns ip address tailscale", file: "NetworkPage.qml" },
        { id: "sound", icon: "volume_up", label: "Sound", words: "volume speakers microphone mixer lyrics", file: "SoundPage.qml" },
        { id: "power", icon: "battery_android_bolt", label: "Power", words: "battery sleep suspend hibernate lid charging saver performance", file: "PowerPage.qml" },
        { group: "Apps", id: "apps", icon: "apps", label: "Apps", words: "default browser mail autostart startup login restore session terminal web page app website pwa", file: "AppsPage.qml" },
        { id: "capture", icon: "photo_camera", label: "Screenshots and video", words: "capture record screenshot ocr text color picker gif", file: "CapturePage.qml" },
        { id: "time", icon: "calendar_today", label: "Time and calendar", words: "clock alarm timer pomodoro agenda todo notes world screen timezone zone ntp language locale region", file: "TimePage.qml" },
        { id: "weather", icon: "partly_cloudy_day", label: "Weather", file: "WeatherPage.qml" },
        { id: "ai", icon: "smart_toy", label: "AI", file: "AiPage.qml" },
        { group: "System", id: "system", icon: "laptop_chromebook", label: "System", words: "info about install more extras programs updates usb drives disk space password printer print cups backup restore reset save", file: "SystemPage.qml" },
        { id: "security", icon: "shield", label: "Security and lock screen", words: "password fingerprint privacy firewall ufw face picture avatar user account ssh remote log in from another computer who listens ports login screen greeter", file: "SecurityPage.qml" },
        { id: "extensions", icon: "extension", label: "Extensions", words: "plugins addons hooks events automation commands", file: "ExtensionsPage.qml" },
        { id: "hyprland", icon: "data_object", label: "Everything in Hyprland", words: "advanced all options config", file: "HyprlandPage.qml" },
        { id: "about", icon: "info", label: "About", file: "AboutPage.qml" }
    ]

    property var options: []      // { page, label, desc }

    function search(text: string): var {
        if (!reader.running && options.length === 0)
            reader.running = true;
        if (!Plugins.looked)
            Plugins.look();
        const extensions = pages.find(p => p.id === "extensions");
        // Only what fits well. And if an app or an action has the same name, that comes first
        const fits = (items, keysOf, atLeast) => Fuzzy.rank(text, items, keysOf).filter(r => r.score > atLeast);
        const found = [
            ...fits(pages, p => [p.label, p.words], 510).map(r => ({ page: r.item, label: r.item.label, desc: "Settings", score: r.score - 30 })),
            ...fits(options, o => [o.label, "", o.desc], 550).map(r => ({ page: r.item.page, label: r.item.label, desc: `Settings  ·  ${r.item.page.label}`, option: r.item.label, score: r.score - 150 })),
            ...fits(Plugins.list, p => [p.name, "", p.description], 560).map(r => ({ page: extensions, label: r.item.name, desc: `Settings  ·  Extensions${Config.plugins.on.includes(r.item.id) ? "" : "  ·  off"}`, option: r.item.name, score: r.score - 180 }))
        ];
        return found.sort((a, b) => b.score - a.score).map(f => ({
            name: f.label, desc: f.desc, symbol: f.page.icon, score: f.score, page: f.page, option: f.option ?? "", later: true,
            run: () => Visibilities.open("settings", f.option ? `${f.page.id}/${f.option}` : f.page.id)
        }));
    }

    Process {
        id: reader
        command: ["grep", "-HoE", "^ *(label|title|desc): \"[^\"]+\"", ...root.pages.map(p => `${Paths.data}/modules/settings/${p.file}`)]
        stdout: StdioCollector {
            onStreamFinished: {
                const list = [];
                for (const line of text.split("\n")) {
                    const m = line.match(/([^\/]+\.qml): *(label|title|desc): "(.+)"$/);
                    if (!m)
                        continue;
                    if (m[2] === "desc" && list.length)
                        list[list.length - 1].desc = m[3];
                    else if (m[2] === "label")
                        list.push({ page: root.pages.find(p => p.file === m[1]), label: m[3], desc: "" });
                }
                root.options = list;
            }
        }
    }
}

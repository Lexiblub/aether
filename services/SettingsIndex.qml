pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.utils
import "../utils/Fuzzy.js" as Fuzzy

/**
 * The pages of the settings app, and a search over every option on them. The options are
 * read from the source of the pages, so a new one is found without adding it anywhere.
 */
Singleton {
    id: root

    readonly property list<var> pages: [
        { id: "appearance", icon: "palette", label: "Appearance", file: "AppearancePage.qml" },
        { id: "bar", icon: "space_dashboard", label: "Bar", file: "BarPage.qml" },
        { id: "windows", icon: "select_window_2", label: "Windows and dock", words: "overview switcher corners scratchpad rules", file: "WindowsPage.qml" },
        { id: "notifications", icon: "notifications", label: "Notifications", words: "popups do not disturb quiet hours osd", file: "NotificationsPage.qml" },
        { id: "sound", icon: "volume_up", label: "Sound", words: "volume speakers microphone mixer lyrics", file: "SoundPage.qml" },
        { id: "launcher", icon: "search", label: "Launcher", words: "snippets commands terminal currency", file: "LauncherPage.qml" },
        { id: "modules", icon: "tune", label: "Modules", file: "ModulesPage.qml" },
        { id: "power", icon: "battery_android_bolt", label: "Power", file: "PowerPage.qml" },
        { id: "ai", icon: "smart_toy", label: "AI", file: "AiPage.qml" },
        { id: "capture", icon: "photo_camera", label: "Screenshots and video", words: "capture record screenshot ocr text color picker gif", file: "CapturePage.qml" },
        { id: "time", icon: "calendar_today", label: "Time and calendar", words: "clock alarm timer pomodoro agenda todo notes world screen", file: "TimePage.qml" },
        { id: "weather", icon: "partly_cloudy_day", label: "Weather", file: "WeatherPage.qml" },
        { id: "security", icon: "shield", label: "Security", file: "SecurityPage.qml" },
        { id: "about", icon: "info", label: "About", file: "AboutPage.qml" }
    ]

    property list<var> options: []      // { page, label, desc }

    function search(text: string): list<var> {
        if (!reader.running && options.length === 0)
            reader.running = true;
        const found = [
            ...Fuzzy.rank(text, pages, p => [p.label, p.words]).map(r => ({ page: r.item, label: r.item.label, desc: "Settings", score: r.score - 30 })),
            ...Fuzzy.rank(text, options, o => [o.label, o.desc]).map(r => ({ page: r.item.page, label: r.item.label, desc: `Settings  ·  ${r.item.page.label}`, option: r.item.label, score: r.score - 70 }))
        ];
        return found.filter(f => f.score > 480).sort((a, b) => b.score - a.score).map(f => ({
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

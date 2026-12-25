pragma Singleton
import Quickshell
import QtQuick
import qs.config

/**
 * What the bar can be made of. Config.bar.start, .center and .end say what is where.
 *
 *   file    in modules/bar/
 *   flag    an older option in Config.bar that also switches it off
 */
Singleton {
    id: root

    readonly property var all: [
        { id: "launcher", name: "Launcher button", icon: "asterisk", file: "LauncherButton.qml" },
        { id: "workspaces", name: "Workspaces", icon: "more_vert", file: "Workspaces.qml", flag: "showWorkspaces" },
        { id: "window", name: "Current window", icon: "web_asset", desc: "Right-click for its menu", file: "ActiveWindow.qml", flag: "showActiveWindow" },
        { id: "taskbar", name: "Open windows", icon: "view_column", desc: "An icon for each window of this workspace", file: "Taskbar.qml" },
        { id: "submap", name: "Set of keys", icon: "keyboard_command_key", desc: "Its name, while your keys do something else (a submap). Click to leave it", file: "SubmapButton.qml" },
        { id: "layout", name: "Window layout", icon: "auto_awesome_mosaic", desc: "How this workspace arranges its windows. Click for the next one", file: "LayoutButton.qml" },
        { id: "media", name: "Music", icon: "music_note", desc: "While something plays", file: "MediaButton.qml", flag: "showMedia" },
        { id: "tray", name: "Tray icons", icon: "apps", desc: "Of apps that run in the background", file: "Tray.qml", flag: "showTray" },
        { id: "privacy", name: "Privacy", icon: "privacy_tip", desc: "While something uses the microphone, the camera or your screen", file: "PrivacyDots.qml" },
        { id: "recording", name: "Recording", icon: "screen_record", desc: "While you record the screen. Click to stop", file: "RecordingButton.qml" },
        { id: "timers", name: "Timers", icon: "timer", desc: "While one is running", file: "TimerButton.qml" },
        { id: "drives", name: "USB drives", icon: "hard_drive", desc: "While one is plugged in. Right-click to eject it", file: "DrivesButton.qml" },
        { id: "updates", name: "Updates", icon: "deployed_code_update", desc: "While there are some", file: "UpdatesButton.qml" },
        { id: "weather", name: "Weather", icon: "partly_cloudy_day", file: "WeatherButton.qml" },
        { id: "stats", name: "Processor and memory", icon: "memory", desc: "Measures all the time, so it costs a little battery", file: "StatsButton.qml" },
        { id: "touch", name: "On-screen keyboard", icon: "keyboard_alt", desc: "While the laptop is folded into a tablet", file: "TouchButton.qml" },
        { id: "keyboard", name: "Keyboard layout", icon: "keyboard", desc: "If you have more than one. Click for the next one", file: "KeyboardButton.qml" },
        { id: "status", name: "Status icons", icon: "network_wifi", desc: "Network, Bluetooth, sound and battery", file: "StatusIcons.qml", flag: "showStatusIcons" },
        { id: "bell", name: "Notifications", icon: "notifications", desc: "How many are waiting. Right-click for do not disturb", file: "BellButton.qml" },
        { id: "clock", name: "Clock", icon: "schedule", file: "Clock.qml", flag: "showClock" },
        { id: "power", name: "Power button", icon: "power_settings_new", file: "PowerButton.qml" },
        { id: "space", name: "Space", icon: "space_bar", file: "Space.qml" }
    ]

    /** The modules that belong to a part of the bar: "start", "center" or "end". */
    function of(part: string): var {
        return Config.bar[part].map(id => find(id)).filter(m => m && (!m.flag || Config.bar[m.flag])).map(m => m.id);
    }

    function find(id: string): var {
        const own = id.startsWith("own:") ? Config.bar.buttons.find(b => b.name === id.slice(4)) : null;
        if (own)
            return { id, name: own.name, icon: own.icon || "smart_button", desc: own.command, file: "OwnButton.qml" };
        return all.find(m => m.id === id) ?? Plugins.pieces.find(m => m.id === id) ?? null;
    }

    function place(id: string): string {
        return ["start", "center", "end"].find(part => Config.bar[part].includes(id)) ?? "";
    }

    /** The ones that are not in the bar at the moment. */
    readonly property var unused: [...all, ...Plugins.pieces, ...Config.bar.buttons.map(b => find(`own:${b.name}`))]
        .filter(m => m.id === "space" || !place(m.id) || m.flag && !Config.bar[m.flag])

    function add(id: string, part: string): void {
        const flag = find(id)?.flag;
        if (flag)
            Config.bar[flag] = true;
        if (id !== "space")
            remove(id);
        Config.bar[part] = [...Config.bar[part], id];
    }

    function remove(id: string): void {
        const part = place(id);
        if (part)
            Config.bar[part] = Config.bar[part].filter(m => m !== id);
    }

    /** One step along the bar, and from the end of one part to the next part. */
    function move(part: string, index: int, by: int): void {
        const parts = ["start", "center", "end"];
        const list = [...Config.bar[part]];
        const [id] = list.splice(index, 1);
        const to = index + by;
        if (to >= 0 && to <= list.length) {
            list.splice(to, 0, id);
            Config.bar[part] = list;
            return;
        }
        const other = parts[parts.indexOf(part) + by];
        if (!other)
            return;
        Config.bar[part] = list;
        Config.bar[other] = by > 0 ? [id, ...Config.bar[other]] : [...Config.bar[other], id];
    }
}

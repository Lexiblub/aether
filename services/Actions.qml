pragma Singleton
import Quickshell
import QtQuick
import qs.config
import qs.utils
import "../utils/When.js" as When

/**
 * Everything that Aether can do on demand, in one list. The launcher finds these, keys
 * and screen corners can run them, and so can 'aether do <id>'.
 *
 *   id      its name for keys and scripts. People use them in their configs: never rename one.
 *   words   the launcher finds it by these, too
 *   when    leaves it out on a laptop where it cannot work
 *   now     how it is at the moment. The launcher shows it
 *   up      when the key is let go again
 *   locked  also works on the lock screen
 *   hidden  not in any list, only for Aether's own keys
 *
 * Keep each one on a line of its own: 'aether keys --names' reads this file.
 */
Singleton {
    id: root

    function find(id: string): var {
        const small = id.toLowerCase(), is = a => a.id.toLowerCase() === small;     // "controlCenter" is fine, too
        return all.find(is) ?? own().find(is) ?? null;
    }

    /** Those of extensions, and what you made yourself. */
    function own(): var {
        return [...(Config.plugins.on.length ? Plugins.actions : []), ...(Config.modes.list.length ? OwnModes.actions : []),
            ...(Config.windows.arrangements.length ? Arrangements.actions : [])];
    }

    function run(id: string, arg: string): bool {
        const action = find(id);
        if (!action || (Visibilities.locked && !action.locked))
            return false;
        action.run(arg);
        return true;
    }

    /** The ones that make sense here and now, for lists to choose from. */
    function usable(): var {
        return [...all, ...own()].filter(a => !a.hidden && (!a.when || a.when()));
    }

    function state(on: bool): string {
        return on ? "On" : "Off";
    }

    function repair(icon: string, text: string, command: string): void {
        Quickshell.execDetached(["sh", "-c", command]);
        Indicator.say(icon, text);
    }

    /** The same for an OptionSelect, each in its group. */
    function choices(): var {
        const groups = {};
        for (const a of usable())
            (groups[a.group || "Extensions"] = groups[a.group || "Extensions"] ?? []).push({ name: a.name, symbol: a.symbol, value: a.id });
        return [{ name: "Nothing", value: "" }, ...Object.keys(groups).map(g => ({ name: g, entries: groups[g] }))];
    }

    /** Something from hypr/aether-tools.lua. */
    function tool(code: string): void {
        Hypr.run(`require("aether-tools").${code}`, null);
    }

    function script(name: string, ...args): void {
        Quickshell.execDetached([`${Paths.scripts}/${name}`, ...args]);
    }

    readonly property var all: [
        // ----- panels -----
        { id: "launcher", group: "Panels", name: "Launcher", desc: "Find apps, files and everything else", symbol: "search", run: arg => Visibilities.toggle("launcher", arg) },
        { id: "clipboard", group: "Panels", name: "Clipboard history", desc: "Everything you copied", symbol: "content_paste", words: "paste copy", run: () => Visibilities.toggle("launcher", ";") },
        { id: "emoji", group: "Panels", name: "Emoji and symbols", desc: "Pick one to copy it", symbol: "mood", words: "smiley character", run: () => Visibilities.toggle("launcher", ":") },
        { id: "apps", group: "Panels", name: "All apps", desc: "As large icons", symbol: "apps", words: "grid drawer launchpad icons", run: () => Visibilities.toggle("apps", "") },
        { id: "controlcenter", group: "Panels", name: "Control center", desc: "Quick settings and notifications", symbol: "tune", run: arg => Visibilities.toggle("controlcenter", arg) },
        { id: "dashboard", group: "Panels", name: "Dashboard", desc: "Calendar, to-do, timers, notes and weather", symbol: "calendar_today", words: "today agenda appointments todo", run: arg => Visibilities.toggle("dashboard", arg) },
        { id: "joinMeeting", group: "Panels", name: "Join the video meeting", desc: "The one in your calendar that is on, or begins soon", symbol: "video_call", words: "zoom teams meet call conference", run: () => Agenda.join() },
        { id: "calendar", group: "Panels", name: "Calendar", desc: "Appointments and to-dos, day by day", symbol: "calendar_month", words: "agenda appointments events dates", now: () => Agenda.upcoming ? `${Agenda.upcoming.summary}, ${When.describe(Agenda.upcoming.start)}` : "", run: () => Visibilities.toggle("dashboard", "") },
        { id: "timers", group: "Panels", name: "Timers and alarms", desc: "Also a stopwatch and pomodoro", symbol: "timer", words: "alarm clock stopwatch pomodoro reminder", run: () => Visibilities.toggle("dashboard", "timers") },
        { id: "timer", group: "Panels", name: "Start a timer", desc: "Or an alarm: aether do timer \"10m tea\"", symbol: "timer", hidden: true, run: arg => arg && Timers.start(arg) ? Indicator.say("timer", arg) : Visibilities.open("dashboard", "timers") },
        { id: "pomodoro", group: "Panels", name: "Pomodoro", desc: "Start or stop working in rounds", symbol: "target", words: "focus work timer", run: () => Timers.pomodoro ? Timers.stopPomodoro() : Timers.startPomodoro() },
        { id: "stopwatch", group: "Panels", name: "Stopwatch", desc: "Start or stop it", symbol: "timer_arrow_up", run: () => Timers.toggleStopwatch() },
        { id: "todo", hidden: true, run: arg => arg ? Todo.add(arg) : Visibilities.open("dashboard", "") },
        { id: "notes", group: "Panels", name: "Notes", desc: "Write something down", symbol: "sticky_note_2", words: "memo text", run: () => Visibilities.toggle("dashboard", "notes") },
        { id: "weather", group: "Panels", name: "Weather", desc: "The next hours and days", symbol: "partly_cloudy_day", words: "forecast rain temperature", when: () => Weather.ready, run: () => Visibilities.toggle("dashboard", "weather") },
        { id: "session", group: "Panels", name: "Power menu", desc: "Lock, sleep, restart, shut down", symbol: "power_settings_new", words: "shutdown reboot logout suspend", run: () => Visibilities.toggle("session", "") },
        { id: "assistant", group: "Panels", name: "Assistant", desc: "Ask the AI assistant", symbol: "smart_toy", words: "ai chat", run: arg => Visibilities.toggle("assistant", arg) },
        { id: "askSelection", group: "Panels", name: "Ask about the selected text", desc: "The assistant explains it, corrects it or answers it", symbol: "contextual_token", words: "ai explain summarize translate rewrite", when: () => Config.ai.enabled, run: () => Ai.askSelection() },
        { id: "askScreen", group: "Panels", name: "Ask about a part of the screen", desc: "The assistant looks at a picture of it", symbol: "image_search", words: "ai lens circle picture explain solve", when: () => Config.ai.enabled, run: () => Ai.askScreen() },
        { id: "readAloud", group: "Panels", name: "Read the selected text aloud", desc: "Again, and it is quiet", symbol: "text_to_speech", words: "voice speak speech listen", run: () => Speech.selection() },
        { id: "settings", group: "Panels", name: "Settings", desc: "Change how Aether looks and works", symbol: "settings", words: "preferences options", run: arg => arg ? Visibilities.open("settings", arg) : Visibilities.toggle("settings", "") },

        { id: "welcome", group: "Panels", name: "Welcome", desc: "The first choices again", symbol: "waving_hand", words: "first start tour setup wizard introduction", run: () => Visibilities.toggle("welcome", "") },
        { id: "keys", group: "Panels", name: "All keys", desc: "What every key does", symbol: "keyboard", words: "shortcuts keybinds cheat sheet help", run: () => Visibilities.toggle("keys", "") },

        { id: "media", group: "Panels", name: "Music", desc: "The player, its volume and the words of the song", symbol: "music_note", words: "lyrics song player", run: () => Visibilities.toggle("media", "") },
        { id: "screenReader", group: "Panels", name: "Screen reader", desc: "Reads out what is on the screen, on or off. Needs orca", symbol: "record_voice_over", words: "orca blind accessibility speech", run: () => Quickshell.execDetached(["sh", "-c", 'pkill -x orca || { command -v orca >/dev/null && exec orca; } || notify-send --app-name=Aether --icon=preferences-desktop-accessibility -- "The screen reader is not installed" "It is called orca."']) },
        { id: "tasks", group: "Panels", name: "Task manager", desc: "Which programs use the processor and the memory", symbol: "monitoring", words: "processes kill cpu ram memory system monitor top", run: () => Visibilities.toggle("tasks", "") },
        { id: "updates", group: "Panels", name: "Updates", desc: "New versions of your packages, and Arch news", symbol: "deployed_code_update", words: "upgrade pacman packages aur flatpak", now: () => Config.updates.check && Updates.count ? `${Updates.count} new` : "", run: () => Visibilities.toggle("updates", "") },
        { id: "systemInfo", group: "Panels", name: "About this laptop", desc: "Its parts, its health and its versions", symbol: "info", words: "system information hardware neofetch fastfetch", run: () => Visibilities.open("settings", "system") },
        { id: "cleanUp", group: "Panels", name: "Free up space", desc: "Old packages, logs and trash. Asks before each step", symbol: "cleaning_services", words: "disk full cleanup orphans cache", run: () => Apps.terminal([`${Paths.scripts}/clean-up.sh`], false) },
        { id: "checkUpdates", hidden: true, run: () => Updates.check() },
        { id: "screens", group: "Panels", name: "Second screen", desc: "Laptop only, the same on both, side by side or second only", symbol: "screenshot_monitor", words: "projector monitor display mirror extend", run: () => Visibilities.toggle("screens", "") },
        { id: "battery", group: "Panels", name: "Battery", desc: "How it was used, and what needs the most", symbol: "battery_full", words: "charge power percent left", when: () => Battery.present, now: () => `${Battery.percent}%, ${Battery.status[0].toLowerCase()}${Battery.status.slice(1)}`, run: () => Visibilities.toggle("controlcenter", "battery") },
        { id: "wifi", group: "Panels", name: "Wi-Fi networks", desc: "Connect to another one", symbol: "wifi", words: "wlan internet network", now: () => Network.ssid || (Network.ethernet ? "Cable" : "Not connected"), run: () => Visibilities.toggle("controlcenter", "wifi") },
        { id: "bluetooth", group: "Panels", name: "Bluetooth devices", desc: "Connect or pair headphones, a mouse...", symbol: "bluetooth", words: "pair headset", now: () => BluetoothSvc.devices.filter(d => d.connected).map(d => d.name).join(", "), when: () => BluetoothSvc.available, run: () => Visibilities.toggle("controlcenter", "bluetooth") },
        { id: "vpn", group: "Panels", name: "VPN", desc: "Switch one on or off", symbol: "vpn_key", words: "wireguard openvpn tailscale", run: () => Visibilities.toggle("controlcenter", "vpn") },
        { id: "hotspot", group: "Panels", name: "Hotspot", desc: "Share the internet of this laptop over Wi-Fi", symbol: "wifi_tethering", words: "tethering access point", now: () => state(Hotspot.on), when: () => Hotspot.possible, run: () => Visibilities.toggle("controlcenter", "hotspot") },
        { id: "phone", group: "Panels", name: "Phone", desc: "Send files, ring it, see its battery", symbol: "smartphone", words: "kde connect android", when: () => Phone.installed, run: () => Visibilities.toggle("controlcenter", "phone") },
        { id: "airplane", group: "Laptop", name: "Airplane mode", desc: "Wi-Fi, Bluetooth and mobile data off", symbol: "travel", words: "flight radio", run: () => Network.toggleAirplane() },
        { id: "drives", group: "Panels", name: "USB drives", desc: "Open them, or make them safe to unplug", symbol: "hard_drive", words: "eject mount stick disk", run: () => Visibilities.toggle("controlcenter", "drives") },
        { id: "mixer", group: "Panels", name: "Volume of each app", desc: "And which speakers and microphone to use", symbol: "instant_mix", words: "mixer sound output input device", now: () => `${Math.round(Audio.volume * 100)}%`, run: () => Visibilities.toggle("controlcenter", "sound") },

        { id: "terminal", group: "Apps", name: "Terminal", symbol: "terminal", words: "console shell", run: () => Apps.terminal([], false) },
        { id: "files", group: "Apps", name: "Files", desc: "Your home folder", symbol: "folder", words: "file manager explorer", run: () => Apps.openWith(Paths.home) },
        { id: "browser", group: "Apps", name: "Web browser", symbol: "language", words: "internet", run: () => Apps.openDefault("x-scheme-handler/https") },
        { id: "mail", group: "Apps", name: "Mail", symbol: "mail", words: "email", run: () => Apps.openDefault("x-scheme-handler/mailto") },

        // ----- windows -----
        { id: "overview", group: "Windows", name: "Overview", desc: "All workspaces at once", symbol: "overview", words: "expose mission control workspaces", run: () => Visibilities.toggle("overview", "") },
        { id: "jump", group: "Windows", name: "Jump to a window", desc: "Each one shows a letter. Press it, or with Shift to swap places", symbol: "text_fields", words: "letters hints switch focus vimium easymotion", run: () => Hints.toggle("windows") },
        { id: "pointerKeys", group: "Windows", name: "Steer the pointer with the keys", desc: "Point and click without a touchpad or a mouse", symbol: "ads_click", words: "keyboard mouse cursor click warpd grid accessibility", run: () => Hints.toggle("pointer") },
        { id: "windowMenu", group: "Windows", name: "Window menu", desc: "What to do with this window", symbol: "web_asset", words: "float pin opacity rule layout", run: () => Visibilities.toggle("launcher", "%") },
        { id: "minimize", group: "Windows", name: "Put the window away", desc: "Until you bring it back", symbol: "minimize", run: () => Windows.minimize("") },
        { id: "restore", group: "Windows", name: "Bring back the last window", desc: "That you put away", symbol: "web_asset", words: "unminimize", run: () => Windows.restoreLast() },
        { id: "reopen", group: "Windows", name: "Open the last closed app again", desc: "And with the same again the one before it", symbol: "history", words: "undo close reopen restore", run: () => Windows.reopen() },
        { id: "urgent", group: "Windows", name: "Go to the window that wants something", desc: "Or to the one you used before", symbol: "priority_high", words: "urgent attention last previous", run: () => Hypr.dispatch("hl.dsp.focus({ urgent_or_last = true })") },
        { id: "toEmpty", group: "Windows", name: "Move the window to an empty workspace", symbol: "open_in_new", words: "free next alone", run: () => Windows.act(Windows.active(), "move", { workspace: "empty" }) },
        { id: "swapScreens", group: "Windows", name: "Swap what the screens show", desc: "The workspaces of this screen and the next one", symbol: "swap_horiz", words: "monitor exchange projector", when: () => Quickshell.screens.length > 1, run: () => Hypr.dispatch(`hl.dsp.workspace.swap_monitors({ monitor1 = "current", monitor2 = "+1" })`) },
        { id: "workspaceToScreen", group: "Windows", name: "Move the workspace to the other screen", desc: "With all its windows", symbol: "tv_displays", words: "monitor send", when: () => Quickshell.screens.length > 1, run: () => Hypr.dispatch(`hl.dsp.workspace.move({ monitor = "+1" })`) },
        { id: "pauseApp", group: "Windows", name: "Pause this program", desc: "It uses no processor time until you do the same again", symbol: "pause_circle", words: "freeze stop suspend sigstop battery", run: () => Windows.refresh(() => { const w = Windows.clients.find(c => c.address === (Windows.active() || Windows.last)); if (w) Windows.pause(w); }) },
        { id: "arrangements", group: "Windows", name: "Arrangements", desc: "Apps that open together, each in its place", symbol: "space_dashboard", words: "project workspace session layout save", run: name => name ? Arrangements.open(name) : Visibilities.open("settings", "windows") },
        { id: "saveArrangement", hidden: true, run: name => Arrangements.save(name) },
        { id: "showDesktop", group: "Windows", name: "Show the desktop", desc: "And the same again to go back", symbol: "desktop_windows", run: () => root.tool("show_desktop()") },
        { id: "cornerWindow", group: "Windows", name: "Small window in the corner", desc: "On top, on every workspace", symbol: "picture_in_picture_alt", words: "pip picture in picture", run: () => root.tool("corner_window()") },
        { id: "dropdown", group: "Windows", name: "Drop-down terminal", desc: "Slides in from the top", symbol: "terminal", words: "quake console guake", run: () => Windows.scratchpad("terminal", `${Paths.scripts}/terminal.sh`, Config.windows.dropdownHeight) },
        { id: "scratchpad", group: "Windows", name: "Scratchpad", desc: "A workspace that lies on top of the others", symbol: "layers", words: "special workspace", run: arg => Windows.openScratchpad(arg) },
        { id: "toScratchpad", group: "Windows", name: "Move the window to the scratchpad", symbol: "move_to_inbox", run: () => Windows.act(Windows.active(), "move", { workspace: "special:scratchpad", follow: false }) },
        { id: "nextLayout", group: "Windows", name: "Arrange the windows differently", desc: "The next layout for this workspace", symbol: "auto_awesome_mosaic", words: "layout tiling grid master scrolling", run: () => Windows.nextLayout() },
        { id: "group", group: "Windows", name: "Group windows", desc: "Like tabs. The same again takes the group apart", symbol: "tab", words: "tabs tabbed", run: () => Hypr.dispatch("hl.dsp.group.toggle()") },
        { id: "forceQuit", group: "Windows", name: "Force a window to quit", desc: "Click on the one that hangs. What is not saved gets lost", symbol: "dangerous", words: "kill hung frozen xkill close", run: () => Hypr.request("kill", null) },
        { id: "findPointer", group: "Windows", name: "Where is the pointer?", desc: "Shows a ring around it", symbol: "my_location", words: "mouse cursor find locate", run: () => Indicator.findPointer() },
        { id: "zoomIn", group: "Windows", name: "Magnify the screen", symbol: "zoom_in", words: "zoom magnifier larger", run: () => root.tool("zoom(0.35)") },
        { id: "zoomOut", group: "Windows", name: "Magnify the screen less", symbol: "zoom_out", run: () => root.tool("zoom(-0.26)") },
        { id: "zoomReset", group: "Windows", name: "Magnifier off", symbol: "search_off", run: () => root.tool("zoom(0)") },
        { id: "rescueWindows", group: "Windows", name: "Rescue lost windows", desc: "Those that are outside of every screen", symbol: "sos", run: () => root.tool("rescue()") },
        { id: "closeAll", group: "Windows", name: "Close all windows of this workspace", symbol: "close", run: () => root.tool("close_all()") },
        { id: "clean", group: "Laptop", name: "Clean the laptop", desc: "Keys, touchpad and screen do nothing for a minute", symbol: "cleaning_services", words: "wipe keyboard dust lock keys touch", run: () => Modes.cleaning = true },
        { id: "modes", group: "Panels", name: "Your modes", desc: "Work, evening, presentation: several settings at once", symbol: "tune", words: "mode routine profile focus", run: name => name ? OwnModes.toggle(name) : Visibilities.toggle("controlcenter", "modes") },
        { id: "gameMode", group: "Windows", name: "Game mode", desc: "No animations, gaps or popups", symbol: "sports_esports", words: "performance", now: () => state(Modes.game), run: () => Modes.game = !Modes.game },
        { id: "focusMode", group: "Windows", name: "Focus mode", desc: "Hides what distracts from this window", symbol: "center_focus_strong", words: "concentrate zen quiet", now: () => state(Modes.focus), run: () => Modes.focus = !Modes.focus },
        { id: "dock", group: "Windows", name: "Dock on or off", symbol: "dock_to_bottom", now: () => state(Config.dock.enabled), run: () => Config.dock.enabled = !Config.dock.enabled },
        { id: "switch", hidden: true, run: () => Switcher.step(1) },
        { id: "switchBack", hidden: true, run: () => Switcher.step(-1) },
        { id: "switchDone", hidden: true, run: () => Switcher.finish() },
        { id: "switchCancel", hidden: true, run: () => Switcher.cancel() },

        // ----- session -----
        { id: "lock", group: "Session", name: "Lock", desc: "Lock the screen", symbol: "lock", locked: true, run: () => Visibilities.locked = true },
        { id: "screenOff", group: "Session", name: "Turn the screen off", desc: "Until you touch the laptop. Everything goes on", symbol: "desktop_access_disabled", words: "dark monitor display dpms black", locked: true, run: () => Idle.darken() },
        { id: "keepAwake", group: "Session", name: "Keep awake", desc: "No lock, no dark screen and no sleep until you switch it off", symbol: "coffee", words: "caffeine idle inhibit", now: () => state(Idle.keepAwake), run: () => { Idle.keepAwake = !Idle.keepAwake; Indicator.say("coffee", Idle.keepAwake ? "Stays awake" : "May sleep again"); } },
        { id: "suspend", group: "Session", name: "Sleep", desc: "Until you open the lid or press a key", symbol: "dark_mode", words: "suspend standby", locked: true, run: () => Session.suspend() },
        { id: "hibernate", group: "Session", name: "Hibernate", desc: "Turns the laptop off, and later everything is as before", symbol: "mode_standby", words: "suspend to disk", run: () => Visibilities.open("session", "hibernate") },
        { id: "logout", group: "Session", name: "Log out", symbol: "logout", words: "sign out exit", run: () => Visibilities.open("session", "logout") },
        { id: "reboot", group: "Session", name: "Restart", symbol: "restart_alt", words: "reboot", run: () => Visibilities.open("session", "reboot") },
        { id: "restartShell", group: "Session", name: "Restart Aether", desc: "Only the shell. Your windows stay open", symbol: "refresh", words: "reload shell", run: () => Quickshell.execDetached([`${Paths.data}/bin/aether`, "restart"]) },
        { id: "shutdown", group: "Session", name: "Shut down", desc: "Or type: shutdown in 30 min", symbol: "power_settings_new", words: "power off poweroff turn off", run: arg => parseInt(arg) > 0 ? Session.powerOffIn(parseInt(arg)) : Visibilities.open("session", "shutdown") },

        // ----- capture -----
        { id: "capture", group: "Capture", name: "Capture tools", desc: "Picture, text, QR code, color, pin or video of a part of the screen", symbol: "screenshot_frame", hidden: true, run: arg => Capture.begin(arg) },
        { id: "screenshot", group: "Capture", name: "Screenshot", desc: "Of a part of the screen, or a window", symbol: "screenshot_region", words: "capture snip print picture", run: () => Capture.begin("picture") },
        { id: "screenshotScreen", group: "Capture", name: "Screenshot of the screen", desc: "All of it, at once", symbol: "fullscreen", run: () => Capture.screen() },
        { id: "screenshotWindow", group: "Capture", name: "Screenshot of the window", desc: "The one in use, at once", symbol: "select_window", run: () => Capture.window() },
        { id: "longScreenshot", group: "Capture", name: "Long screenshot", desc: "Of a chat or a page that is longer than the screen, while you scroll", symbol: "swipe_vertical", words: "scrolling capture page web", run: () => Capture.begin("long") },
        { id: "readText", group: "Capture", name: "Copy text from the screen", desc: "Also from pictures and videos", symbol: "text_select_start", words: "ocr recognition", run: () => Capture.begin("text") },
        { id: "scanCode", group: "Capture", name: "Scan a QR code", desc: "One that is on the screen", symbol: "qr_code_scanner", words: "barcode", run: () => Capture.begin("code") },
        { id: "showCode", group: "Capture", name: "Show a QR code", desc: "Of the text that you copied, for the camera of a phone", symbol: "qr_code", words: "barcode phone send link", run: arg => Visibilities.open("qr", arg) },
        { id: "pinPicture", group: "Capture", name: "Pin a part of the screen", desc: "It stays on top of the windows", symbol: "keep", words: "always on top sticky", run: () => Capture.begin("pin") },
        { id: "pinClipboard", group: "Capture", name: "Pin the copied picture", desc: "It stays on top of the windows", symbol: "keep", words: "clipboard sticky", run: () => Capture.fromClipboard(file => Capture.pin(file, -1, -1, 0, 0)) },
        { id: "editPicture", group: "Capture", name: "Edit the copied picture", desc: "Draw on it, cut it, black something out", symbol: "edit", words: "annotate clipboard", run: arg => arg ? Capture.editing = arg : Capture.fromClipboard(file => Capture.editing = file) },
        { id: "record", group: "Capture", name: "Record the screen", desc: "Start or stop a recording", symbol: "screen_record", words: "video capture", run: () => Recorder.toggle() },
        { id: "recordPart", group: "Capture", name: "Record a part of the screen", desc: "Or a window, with sound or as a GIF", symbol: "videocam", words: "video capture gif", run: () => Recorder.active ? Recorder.stop() : Capture.begin("record") },
        { id: "saveReplay", group: "Capture", name: "Save the last seconds", desc: "Instant replay, as a video", symbol: "replay", when: () => Config.capture.replay > 0, run: () => Recorder.saveReplay() },
        { id: "pickColor", group: "Capture", name: "Color picker", desc: "Copy a color from the screen", symbol: "colorize", run: () => Capture.begin("color") },
        { id: "measure", group: "Capture", name: "Measure something on the screen", desc: "How wide and high it is", symbol: "straighten", words: "ruler pixel distance size", run: () => Capture.begin("measure") },
        { id: "callLight", group: "Capture", name: "Light for video calls", desc: "A bright frame around the screen that lights up your face", symbol: "wb_iridescent", words: "ring light camera webcam meeting edge", run: () => Capture.light = !Capture.light },
        { id: "drawOnScreen", group: "Capture", name: "Draw on the screen", desc: "To show something to others", symbol: "draw", words: "pen annotate presentation", run: () => Capture.drawing = !Capture.drawing },
        { id: "camera", group: "Capture", name: "Camera mirror", desc: "Look at yourself before a call", symbol: "photo_camera_front", words: "webcam", run: () => root.script("camera.sh") },
        { id: "wipeClipboard", group: "Capture", name: "Wipe clipboard", desc: "Forget everything you copied", symbol: "delete_sweep", run: () => ClipboardSvc.wipe() },

        // ----- looks -----
        { id: "wallpaper", group: "Looks", name: "Wallpaper and colors", desc: "Choose a picture or a theme", symbol: "wallpaper", words: "background theme scheme", run: arg => Visibilities.toggle("wallpaper", arg) },
        { id: "darkMode", group: "Looks", name: "Light or dark", desc: "Switch between the two", symbol: "dark_mode", words: "theme night day", now: () => Theme.isDark ? "Dark" : "Light", run: () => Schemes.toggleDark() },
        { id: "nightLight", group: "Looks", name: "Night light", desc: "Warmer colors for the evening", symbol: "nightlight", words: "blue light redshift gammastep hyprsunset", now: () => state(NightLight.on), run: () => NightLight.toggle() },
        { id: "widgets", group: "Looks", name: "Widgets on the desktop", desc: "Add some, move them, take them away", symbol: "widgets", words: "clock conky", run: () => Widgets.arranging = !Widgets.arranging },
        { id: "invert", group: "Looks", name: "Invert the colors", desc: "Of the whole screen", symbol: "invert_colors", words: "accessibility negative", run: () => Config.filters.invert = !Config.filters.invert },
        { id: "grayscale", group: "Looks", name: "Only gray", desc: "The screen without colors", symbol: "filter_b_and_w", words: "accessibility monochrome black white", run: () => Config.filters.gray = Config.filters.gray > 0 ? 0 : 1 },
        { id: "randomWallpaper", group: "Looks", name: "Random wallpaper", desc: "Another picture from your folder", symbol: "wallpaper", run: () => WallpaperSvc.random() },
        { id: "dynamicColors", group: "Looks", name: "Colors from the wallpaper", desc: "Make a color scheme that fits it", symbol: "palette", run: () => Schemes.set("dynamic") },

        // ----- notifications -----
        { id: "dnd", group: "Notifications", name: "Do not disturb", desc: "Hold back notification popups", symbol: "notifications_off", locked: true, now: () => state(Notifs.quiet), run: () => Notifs.toggleDnd() },
        { id: "quietHour", group: "Notifications", name: "Do not disturb for an hour", symbol: "notifications_paused", run: () => Notifs.quietFor(60) },
        { id: "clearNotifications", group: "Notifications", name: "Clear notifications", desc: "Dismiss all of them", symbol: "clear_all", run: () => Notifs.clearAll() },

        // ----- sound and music -----
        { id: "volumeUp", group: "Sound", name: "Louder", symbol: "volume_up", locked: true, run: () => Audio.increment() },
        { id: "volumeDown", group: "Sound", name: "Quieter", symbol: "volume_down", locked: true, run: () => Audio.decrement() },
        { id: "volumeMute", group: "Sound", name: "Mute", symbol: "volume_off", locked: true, run: () => Audio.toggleMute() },
        { id: "talk", group: "Sound", name: "Talk while you hold the key", desc: "The microphone is only on while you hold it. Switch it on in Settings, Sound", symbol: "record_voice_over", words: "push to talk microphone walkie", when: () => Config.sound.pushToTalk, run: () => Audio.listen(true), up: () => { if (Config.sound.pushToTalk) Audio.listen(false); } },
        { id: "equalizer", group: "Sound", name: "Equalizer on or off", symbol: "graphic_eq", words: "bass treble sound effects", now: () => state(Config.sound.equalizer), run: () => Config.sound.equalizer = !Config.sound.equalizer },
        { id: "micMute", group: "Sound", name: "Mute the microphone", symbol: "mic_off", locked: true, run: () => Audio.toggleMicMute() },
        { id: "repairSound", group: "Sound", name: "Restart the sound", desc: "If there is nothing to hear, or it crackles", symbol: "restart_alt", words: "fix repair broken pipewire audio", run: () => repair("volume_up", "The sound starts again", "systemctl --user restart pipewire.service pipewire-pulse.service wireplumber.service") },
        { id: "nextOutput", group: "Sound", name: "Switch the speakers", desc: "Or headphones: the next ones in the list", symbol: "speaker_group", words: "output device headphones", locked: true, run: () => Audio.nextOutput() },
        { id: "mediaToggle", group: "Sound", name: "Play or pause", symbol: "play_pause", words: "music video", locked: true, run: () => Players.playPause() },
        { id: "mediaNext", group: "Sound", name: "Next track", symbol: "skip_next", locked: true, run: () => Players.next() },
        { id: "mediaPrev", group: "Sound", name: "Previous track", symbol: "skip_previous", locked: true, run: () => Players.previous() },

        // ----- the laptop -----
        { id: "brightnessUp", group: "Laptop", name: "Brighter screen", symbol: "brightness_high", locked: true, when: () => Brightness.available, run: () => Brightness.increment() },
        { id: "brightnessDown", group: "Laptop", name: "Darker screen", symbol: "brightness_low", locked: true, when: () => Brightness.available, run: () => Brightness.decrement() },
        { id: "kbdLightUp", group: "Laptop", name: "Brighter keyboard light", symbol: "backlight_high", locked: true, when: () => KeyboardLight.available, run: () => KeyboardLight.increment() },
        { id: "kbdLightDown", group: "Laptop", name: "Darker keyboard light", symbol: "backlight_low", locked: true, when: () => KeyboardLight.available, run: () => KeyboardLight.decrement() },
        { id: "kbdLightToggle", group: "Laptop", name: "Keyboard light on or off", symbol: "backlight_high_off", locked: true, when: () => KeyboardLight.available, run: () => KeyboardLight.toggle() },
        { id: "keyboard", group: "Laptop", name: "On-screen keyboard", desc: "For a touchscreen", symbol: "keyboard_alt", words: "osk virtual touch tablet", run: () => ScreenKeyboard.toggle() },
        { id: "tabletMode", group: "Laptop", name: "Tablet mode", desc: "Swipes from the edges of the screen", symbol: "tablet", words: "touch 2-in-1 convertible fold", now: () => state(Tablet.on), run: () => Tablet.toggle() },
        { id: "autoBrightness", group: "Laptop", name: "Automatic brightness on or off", symbol: "brightness_auto", words: "light sensor", now: () => state(Config.power.autoBrightness), when: () => AutoBrightness.available, run: () => Config.power.autoBrightness = !Config.power.autoBrightness },
        { id: "repairWifi", group: "Laptop", name: "Restart Wi-Fi", desc: "If it does not work any more, for example after sleep", symbol: "wifi_protected_setup", words: "fix repair broken network", run: () => repair("wifi", "Wi-Fi starts again", "nmcli radio wifi off; sleep 1; nmcli radio wifi on") },
        { id: "repairBluetooth", group: "Laptop", name: "Restart Bluetooth", desc: "If a device does not connect any more", symbol: "bluetooth_searching", words: "fix repair broken headphones", run: () => repair("bluetooth", "Bluetooth starts again", "bluetoothctl power off; sleep 1; rfkill unblock bluetooth; bluetoothctl power on") },
        { id: "chargeLimit", group: "Laptop", name: "Stop charging early", desc: "At about 80 %, to keep the battery healthy", symbol: "battery_change", when: () => Battery.canLimit, run: () => Battery.setLimit(!Battery.limited) },
        { id: "touchpad", group: "Laptop", name: "Touchpad on or off", symbol: "touchpad_mouse", words: "trackpad", now: () => state(Touchpad.on), when: () => Touchpad.available, run: () => Touchpad.toggle() },
        { id: "powerButton", hidden: true, run: () => Session.powerButton() },
        { id: "capsLock", hidden: true, locked: true, run: () => KeyboardLayout.capsPressed() },
        { id: "autoRotate", group: "Laptop", name: "Automatic rotation on or off", symbol: "screen_rotation", locked: true, now: () => state(ScreenRotation.auto), when: () => ScreenRotation.available, run: () => ScreenRotation.toggleAuto() }
    ]
}

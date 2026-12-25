pragma Singleton
import Quickshell
import QtQuick
import qs.config
import qs.utils

/**
 * Everything that Aether can do on demand, in one list. The launcher finds these, keys
 * and screen corners can run them, and so can 'aether do <id>'.
 *
 *   id      its name for keys and scripts. People use them in their configs: never rename one.
 *   words   the launcher finds it by these, too
 *   when    leaves it out on a laptop where it cannot work
 *   locked  also works on the lock screen
 *
 * Keep each one on a line of its own: 'aether keys --names' reads this file.
 */
Singleton {
    id: root

    function find(id: string): var {
        return all.find(a => a.id === id) ?? null;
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
        return all.filter(a => !a.when || a.when());
    }

    function script(name: string, ...args): void {
        Quickshell.execDetached([`${Paths.scripts}/${name}`, ...args]);
    }

    readonly property list<var> all: [
        // ----- panels -----
        { id: "launcher", group: "Panels", name: "Launcher", desc: "Find apps, files and everything else", symbol: "search", run: arg => Visibilities.toggle("launcher", arg) },
        { id: "clipboard", group: "Panels", name: "Clipboard history", desc: "Everything you copied", symbol: "content_paste", words: "paste copy", run: () => Visibilities.toggle("launcher", ";") },
        { id: "emoji", group: "Panels", name: "Emoji and symbols", desc: "Pick one to copy it", symbol: "mood", words: "smiley character", run: () => Visibilities.toggle("launcher", ":") },
        { id: "controlcenter", group: "Panels", name: "Control center", desc: "Quick settings and notifications", symbol: "tune", run: () => Visibilities.toggle("controlcenter", "") },
        { id: "session", group: "Panels", name: "Power menu", desc: "Lock, sleep, restart, shut down", symbol: "power_settings_new", words: "shutdown reboot logout suspend", run: () => Visibilities.toggle("session", "") },
        { id: "assistant", group: "Panels", name: "Assistant", desc: "Ask the AI assistant", symbol: "smart_toy", words: "ai chat", run: arg => Visibilities.toggle("assistant", arg) },
        { id: "capture", group: "Panels", name: "Capture tools", desc: "Screenshot, recording, color picker", symbol: "screenshot_frame", run: () => Visibilities.toggle("capture", "") },
        { id: "settings", group: "Panels", name: "Settings", desc: "Change how Aether looks and works", symbol: "settings", words: "preferences options", run: arg => arg ? Visibilities.open("settings", arg) : Visibilities.toggle("settings", "") },

        // ----- session -----
        { id: "lock", group: "Session", name: "Lock", desc: "Lock the screen", symbol: "lock", locked: true, run: () => Visibilities.locked = true },

        // ----- capture -----
        { id: "screenshot", group: "Capture", name: "Screenshot", desc: "Of a part of the screen", symbol: "screenshot_region", words: "capture snip", run: () => root.script("screenshot.sh", "region") },
        { id: "screenshotScreen", group: "Capture", name: "Screenshot of the screen", desc: "All of it", symbol: "fullscreen", run: () => root.script("screenshot.sh", "screen") },
        { id: "record", group: "Capture", name: "Record the screen", desc: "Start or stop a recording", symbol: "screen_record", words: "video capture", run: () => root.script("record.sh", "toggle") },
        { id: "pickColor", group: "Capture", name: "Color picker", desc: "Copy a color from the screen", symbol: "colorize", run: () => root.script("colorpick.sh") },
        { id: "wipeClipboard", group: "Capture", name: "Wipe clipboard", desc: "Forget everything you copied", symbol: "delete_sweep", run: () => ClipboardSvc.wipe() },

        // ----- looks -----
        { id: "randomWallpaper", group: "Looks", name: "Random wallpaper", desc: "Another picture from your folder", symbol: "wallpaper", run: () => WallpaperSvc.random() },
        { id: "dynamicColors", group: "Looks", name: "Colors from the wallpaper", desc: "Make a color scheme that fits it", symbol: "palette", run: () => WallpaperSvc.setScheme("dynamic") },

        // ----- notifications -----
        { id: "dnd", group: "Notifications", name: "Do not disturb", desc: "Hold back notification popups", symbol: "notifications_off", locked: true, run: () => Notifs.toggleDnd() },
        { id: "clearNotifications", group: "Notifications", name: "Clear notifications", desc: "Dismiss all of them", symbol: "clear_all", run: () => Notifs.clearAll() },

        // ----- sound and music -----
        { id: "volumeUp", group: "Sound", name: "Louder", symbol: "volume_up", locked: true, run: () => Audio.increment() },
        { id: "volumeDown", group: "Sound", name: "Quieter", symbol: "volume_down", locked: true, run: () => Audio.decrement() },
        { id: "volumeMute", group: "Sound", name: "Mute", symbol: "volume_off", locked: true, run: () => Audio.toggleMute() },
        { id: "micMute", group: "Sound", name: "Mute the microphone", symbol: "mic_off", locked: true, run: () => Audio.toggleMicMute() },
        { id: "mediaToggle", group: "Sound", name: "Play or pause", symbol: "play_pause", words: "music video", locked: true, run: () => Players.playPause() },
        { id: "mediaNext", group: "Sound", name: "Next track", symbol: "skip_next", locked: true, run: () => Players.next() },
        { id: "mediaPrev", group: "Sound", name: "Previous track", symbol: "skip_previous", locked: true, run: () => Players.previous() },

        // ----- the laptop -----
        { id: "brightnessUp", group: "Laptop", name: "Brighter screen", symbol: "brightness_high", locked: true, when: () => Brightness.available, run: () => Brightness.increment() },
        { id: "brightnessDown", group: "Laptop", name: "Darker screen", symbol: "brightness_low", locked: true, when: () => Brightness.available, run: () => Brightness.decrement() },
        { id: "kbdLightUp", group: "Laptop", name: "Brighter keyboard light", symbol: "backlight_high", locked: true, when: () => KeyboardLight.available, run: () => KeyboardLight.increment() },
        { id: "kbdLightDown", group: "Laptop", name: "Darker keyboard light", symbol: "backlight_low", locked: true, when: () => KeyboardLight.available, run: () => KeyboardLight.decrement() },
        { id: "kbdLightToggle", group: "Laptop", name: "Keyboard light on or off", symbol: "backlight_high_off", locked: true, when: () => KeyboardLight.available, run: () => KeyboardLight.toggle() },
        { id: "autoRotate", group: "Laptop", name: "Automatic rotation on or off", symbol: "screen_rotation", locked: true, when: () => ScreenRotation.available, run: () => ScreenRotation.toggleAuto() }
    ]
}

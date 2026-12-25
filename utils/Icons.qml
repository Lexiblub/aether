pragma Singleton
import Quickshell
import QtQuick

/** Material Symbols name helpers for dynamic device state. */
Singleton {
    function volume(vol: real, muted: bool): string {
        if (muted || vol <= 0) return "volume_off";
        if (vol < 0.33) return "volume_mute";
        if (vol < 0.66) return "volume_down";
        return "volume_up";
    }

    function wifi(strength: int, connected: bool): string {
        if (!connected) return "signal_wifi_off";
        if (strength >= 80) return "signal_wifi_4_bar";
        if (strength >= 60) return "network_wifi_3_bar";
        if (strength >= 40) return "network_wifi_2_bar";
        if (strength >= 20) return "network_wifi_1_bar";
        return "signal_wifi_0_bar";
    }

    function battery(percent: real, charging: bool): string {
        if (charging) {
            const level = [20, 30, 50, 60, 80, 90].find(l => percent * 100 < l + 5);
            return `battery_charging_${level ?? "full"}`;
        }
        const steps = ["battery_0_bar", "battery_1_bar", "battery_2_bar", "battery_3_bar",
                       "battery_4_bar", "battery_5_bar", "battery_6_bar", "battery_full"];
        return steps[Math.min(7, Math.max(0, Math.round(percent * 7)))];
    }

    function brightness(value: real): string {
        if (value < 0.33) return "brightness_low";
        if (value < 0.66) return "brightness_medium";
        return "brightness_high";
    }

    /** For the kinds of devices that BlueZ knows. */
    function bluetooth(kind: string): string {
        return ({ "audio-headset": "headset_mic", "audio-headphones": "headphones", "audio-card": "speaker", "input-keyboard": "keyboard", "input-mouse": "mouse",
            "input-gaming": "sports_esports", "input-tablet": "stylus", phone: "smartphone", computer: "computer", "camera-photo": "photo_camera", printer: "print" })[kind] ?? "bluetooth";
    }

    function rotation(orientation: string, auto: bool): string {
        if (auto) return "screen_rotation";
        return ["left-up", "right-up"].includes(orientation) ? "screen_lock_portrait" : "screen_lock_landscape";
    }

    /**
     * URL for the icon that an app gives as a name, a path or a URL. "" if the icon
     * theme does not have it, or if it would have to be loaded from the web.
     */
    function app(name): string {
        name = name?.replace("image://icon/", "");
        if (!name) return "";
        if (name.startsWith("/")) return `file://${name}`;
        return /^(file|image):/.test(name) ? name : Quickshell.iconPath(name, true);
    }
}

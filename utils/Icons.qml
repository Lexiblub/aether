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
        if (charging) return "battery_charging_full";
        const steps = ["battery_0_bar", "battery_1_bar", "battery_2_bar", "battery_3_bar",
                       "battery_4_bar", "battery_5_bar", "battery_6_bar", "battery_full"];
        return steps[Math.min(7, Math.max(0, Math.round(percent * 7)))];
    }

    function brightness(value: real): string {
        if (value < 0.33) return "brightness_low";
        if (value < 0.66) return "brightness_medium";
        return "brightness_high";
    }

    function app(desktopEntry): string {
        return Quickshell.iconPath(desktopEntry?.icon, "application-x-executable");
    }
}

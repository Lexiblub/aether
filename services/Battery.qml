pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick
import qs.config

Singleton {
    id: root

    readonly property var device: UPower.displayDevice
    readonly property bool present: device?.isLaptopBattery ?? false
    readonly property real percentage: device?.percentage ?? 0
    readonly property int percent: Math.round(percentage * 100)
    readonly property int state: device?.state ?? UPowerDeviceState.Unknown

    readonly property bool pluggedIn: !UPower.onBattery
    readonly property bool charging: state === UPowerDeviceState.Charging
    readonly property bool low: present && !pluggedIn && percent <= 20

    // "3 h 12 min": until empty, or until full while charging. "" if unknown.
    readonly property string timeLeft: {
        const minutes = Math.round((charging ? device?.timeToFull : device?.timeToEmpty ?? 0) / 60);
        if (!(minutes > 0))
            return "";
        const h = Math.floor(minutes / 60);
        return h > 0 ? `${h} h ${minutes % 60} min` : `${minutes} min`;
    }

    readonly property string status: {
        if (charging)
            return timeLeft ? `Full in ${timeLeft}` : "Charging";
        if (state === UPowerDeviceState.FullyCharged)
            return "Fully charged";
        if (pluggedIn)
            return "Plugged in, not charging"; // a charge limit, or a weak charger
        return timeLeft ? `${timeLeft} left` : "On battery";
    }

    readonly property real watts: Math.abs(device?.changeRate ?? 0)

    // What the battery still holds of its capacity when new. Two on some laptops.
    readonly property string health: UPower.devices.values
        .filter(d => d.isLaptopBattery && d.healthSupported)
        .map(d => `${Math.round(d.healthPercentage)}%`)
        .join(" · ")

    // ----- low battery warnings, one per level until the next charge -----

    readonly property int level: percent <= 5 ? 5 : percent <= 10 ? 10 : percent <= 20 ? 20 : 100
    property int warnedAt: 100

    onPluggedInChanged: {
        if (!pluggedIn)
            return;
        warnedAt = 100;
        Notifs.dismissById(warning.shownId);
    }

    Timer {
        // The delay skips half-loaded values right after login
        interval: 2000
        running: Config.power.lowBatteryWarnings && root.low && root.level < root.warnedAt
        onTriggered: {
            root.warnedAt = root.level;
            const urgent = root.level <= 10;
            Notifs.dismissById(warning.shownId);
            warning.command = ["notify-send", "--print-id", "--app-name=Battery", "--icon=battery-caution",
                `--urgency=${urgent ? "critical" : "normal"}`,
                root.level <= 5 ? "Battery almost empty" : urgent ? "Battery very low" : "Battery low",
                `${root.percent}% left` + (root.timeLeft ? `, about ${root.timeLeft}` : "") + (urgent ? ". Plug in the charger soon." : ".")];
            warning.running = true;
        }
    }

    Process {
        id: warning
        property int shownId: 0
        stdout: StdioCollector {
            onStreamFinished: warning.shownId = parseInt(text) || 0
        }
    }
}

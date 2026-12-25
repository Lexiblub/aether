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

    // ----- charge only up to about 80 %, which keeps the battery healthy for longer -----

    // UPower does it, and remembers it after a restart. Not every laptop can
    property bool canLimit: false
    property bool limited: false
    property int limitAt: 80

    /** Asks UPower once. Nothing to do on a computer without a battery. */
    function lookForLimit(): void {
        if (present && !limitFinder.running)
            limitFinder.running = true;
    }

    function setLimit(on: bool): void {
        limiter.command = ["sh", "-c", root.eachBattery(`busctl call org.freedesktop.UPower "$d" org.freedesktop.UPower.Device EnableChargeThreshold b ${on}`)];
        limiter.running = true;
        limited = on;
    }

    function eachBattery(what: string): string {
        return `for d in $(busctl --json=short call org.freedesktop.UPower /org/freedesktop/UPower org.freedesktop.UPower EnumerateDevices | grep -o '/[^"]*/battery_[^"]*'); do ${what}; done`;
    }

    Process {
        id: limitFinder
        command: ["sh", "-c", root.eachBattery(`for p in ChargeThresholdSupported ChargeThresholdEnabled ChargeEndThreshold; do echo "$p $(busctl get-property org.freedesktop.UPower "$d" org.freedesktop.UPower.Device $p 2>/dev/null)"; done`)]
        stdout: StdioCollector {
            onStreamFinished: {
                root.canLimit = /ChargeThresholdSupported b true/.test(text);
                root.limited = /ChargeThresholdEnabled b true/.test(text);
                const at = text.match(/ChargeEndThreshold u (\d+)/);
                root.limitAt = at && parseInt(at[1]) > 0 && parseInt(at[1]) < 100 ? parseInt(at[1]) : 80;
            }
        }
    }

    Process {
        id: limiter
        onExited: root.lookForLimit()
    }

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
            Hooks.fire("batteryLow", `${root.percent}`);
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

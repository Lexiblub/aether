pragma Singleton
import Quickshell
import Quickshell.Services.UPower
import QtQuick

Singleton {
    readonly property var device: UPower.displayDevice
    readonly property bool present: device?.isLaptopBattery ?? false
    readonly property real percentage: device?.percentage ?? 0
    readonly property bool charging: (device?.state ?? 0) === UPowerDeviceState.Charging
    readonly property bool low: present && !charging && percentage <= 0.15

    readonly property string timeLeft: {
        const secs = charging ? (device?.timeToFull ?? 0) : (device?.timeToEmpty ?? 0);
        if (secs <= 0)
            return "";
        const h = Math.floor(secs / 3600);
        const m = Math.round((secs % 3600) / 60);
        return h > 0 ? `${h}h ${m}m` : `${m}m`;
    }
}

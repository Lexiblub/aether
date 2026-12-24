pragma Singleton
import Quickshell
import QtQuick
import qs.config

/** Keyboard backlight. Goes off while nobody is typing, and comes back by itself. */
Singleton {
    id: root

    readonly property bool available: light.available
    readonly property real value: light.available ? light.level / light.max : 0
    // Most keyboards have 2 or 3 levels, a few have 100 or 255
    readonly property int step: Math.max(1, Math.round(light.max / 10))
    readonly property real stepSize: light.available ? step / light.max : 0.1

    property int lastOn: 0      // level to return to when switched on again
    property int beforeIdle: 0  // level to return to when someone is back

    signal adjusted()

    function set(v: real): void {
        if (!available)
            return;
        light.write(Math.round(Math.max(0, Math.min(1, v)) * light.max));
        beforeIdle = 0;
        adjusted();
    }

    function increment(): void { set((light.level + step) / light.max); }
    function decrement(): void { set((light.level - step) / light.max); }

    function toggle(): void {
        if (light.level > 0) {
            lastOn = light.level;
            set(0);
        } else {
            set((lastOn || light.max) / light.max);
        }
    }

    LightDevice {
        id: light
        which: "keyboard"
        onChangedElsewhere: root.adjusted()
    }

    IdleTimer {
        active: root.available && !Idle.yoursDimsKeyboard
        after: Config.keyboardLight.offAfter
        respectInhibitors: false // off during a film too
        onIsIdleChanged: {
            if (isIdle && light.level > 0) {
                root.beforeIdle = light.level;
                light.write(0);
            } else if (!isIdle && root.beforeIdle > 0) {
                light.write(root.beforeIdle);
                root.beforeIdle = 0;
            }
        }
    }
}

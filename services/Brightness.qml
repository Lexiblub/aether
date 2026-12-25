pragma Singleton
import Quickshell
import QtQuick

/** Brightness of the laptop's own screen. */
Singleton {
    id: root

    readonly property bool available: light.available
    readonly property real value: light.available ? light.level / light.max : 1

    signal adjusted()

    // Small steps where the eye notices them, in the dark
    readonly property list<int> steps: [1, 2, 4, 6, 8, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95, 100]

    function set(v: real): void {
        if (!available)
            return;
        // Never 0: that turns many screens off completely
        light.write(Math.max(1, Math.round(Math.max(0.01, Math.min(1, v)) * light.max)));
        adjusted();
    }

    /** Without telling anyone, for the light sensor. */
    function adapt(v: real): void {
        if (available)
            light.write(Math.max(1, Math.round(Math.max(0.01, Math.min(1, v)) * light.max)));
    }

    function increment(): void {
        const now = Math.round(value * 100);
        set((steps.find(s => s > now) ?? 100) / 100);
    }

    function decrement(): void {
        const now = Math.round(value * 100);
        set((steps.filter(s => s < now).pop() ?? 1) / 100);
    }

    LightDevice {
        id: light
        which: "screen"
        onChangedElsewhere: root.adjusted()
    }
}

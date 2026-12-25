import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.services

/** Tells the lights when the color of the theme changes. rgb.sh does it. */
Scope {
    id: root

    // Lights look paler than a screen, so the color gets stronger. Grey stays white
    readonly property color wanted: {
        const c = Theme.primary;
        return c.hsvSaturation < 0.12 ? "#ffffff" : Qt.hsva(c.hsvHue, Math.min(1, c.hsvSaturation * 1.8 + 0.2), 1, 1);
    }
    property string problem: ""

    onWantedChanged: pause.restart()
    Timer {
        // A theme changes color by color
        id: pause
        running: true
        interval: 1500
        onTriggered: root.send()
    }
    function send(): void {
        if (worker.running)
            return pause.restart();
        worker.command = [Plugins.path("rgb", "rgb.sh"), `${wanted}`.slice(-6), Plugins.option("rgb", "command", "")];
        worker.running = true;
    }
    Process {
        id: worker
        onExited: code => root.problem = code === 0 ? "" : code === 127 ? "Neither openrgb nor asusctl is installed" : "The program for it failed"
    }

    readonly property var actions: [
        { id: "lights", name: "Give the lights the color of the theme again", symbol: "keyboard_external_input", words: "rgb openrgb keyboard led asus", run: () => send() }
    ]
}

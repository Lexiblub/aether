import Quickshell
import Quickshell.Io
import QtQuick
import qs.utils

/**
 * A light with a level in /sys/class: the screen's backlight or the keyboard's.
 * Notices changes made elsewhere, by another program or by a key that the
 * laptop's firmware handles on its own.
 */
Scope {
    id: root

    required property string which      // "screen" | "keyboard", see find-light.sh
    property string name: ""            // stays "" if this laptop has none

    readonly property bool available: max > 0
    property int max: 0
    property int level: 0

    signal changedElsewhere()

    readonly property string kind: which === "screen" ? "backlight" : "leds"
    readonly property string dir: name ? `/sys/class/${kind}/${name}` : ""
    property int pending: -1

    function write(target: int): void {
        level = Math.max(0, Math.min(max, target));
        pending = level;
        if (!writer.running)
            flush();
    }

    // A slider sends values faster than they can be written. Skip the ones in
    // between, but never the last one.
    function flush(): void {
        writer.command = ["brightnessctl", "-q", "-c", kind, "-d", name, "set", `${pending}`];
        pending = -1;
        writer.running = true;
    }

    Process {
        id: writer
        onExited: code => {
            if (root.pending >= 0)
                root.flush();
            else if (code !== 0)
                current.reload(); // not allowed to write: show the real level
        }
    }

    Process {
        running: true
        command: [`${Paths.scripts}/find-light.sh`, root.which]
        stdout: StdioCollector {
            onStreamFinished: root.name = text.trim()
        }
    }

    FileView {
        path: root.dir ? `${root.dir}/max_brightness` : ""
        onLoaded: root.max = parseInt(text()) || 0
    }

    FileView {
        id: current
        path: root.dir ? `${root.dir}/brightness` : ""
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const now = parseInt(text());
            if (isNaN(now) || writer.running)
                return;
            if (root.max === 0) {
                root.level = now; // first read
            } else if (Math.abs(now - root.level) > root.max / 100) {
                // Drivers round, so less than 1 % off is still what was written
                root.level = now;
                root.changedElsewhere();
            }
        }
    }

    // The kernel touches this file when the firmware changes the light
    FileView {
        path: root.dir ? `${root.dir}/${root.which === "screen" ? "actual_brightness" : "brightness_hw_changed"}` : ""
        printErrors: false
        watchChanges: true
        onFileChanged: current.reload()
    }
}

pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.utils

/**
 * Remembers what you open often, so that the launcher can put it first. Stays on this
 * computer, in ~/.local/state/aether/usage.json. What you stop using fades: half of it
 * is forgotten every month.
 */
Singleton {
    id: root

    readonly property real today: Date.now() / 864e5

    function score(key: string): real {
        const [count, day] = memory.used[key] ?? [0, 0];
        return count && count * Math.pow(0.5, (root.today - day) / 30);
    }

    function count(key: string): void {
        const now = Date.now() / 864e5;
        const used = Object.assign({}, memory.used);
        used[key] = [Math.round((score(key) + 1) * 100) / 100, Math.round(now * 100) / 100];
        const keys = Object.keys(used);
        if (keys.length > 400)
            keys.sort((a, b) => score(a) - score(b)).slice(0, 100).forEach(k => delete used[k]);
        memory.used = used;
    }

    function forget(): void {
        memory.used = {};
    }

    FileView {
        path: `${Paths.state}/usage.json`
        printErrors: false
        onAdapterUpdated: writeAdapter()
        Component.onCompleted: waitForJob()     // before anyone changes a value

        adapter: JsonAdapter {
            id: memory
            property var used: ({})     // key: [how often, day it was last used]
        }
    }
}

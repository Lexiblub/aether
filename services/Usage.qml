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
    // What comes out of a file has to be converted at each look, so keep it as it should be
    readonly property var used: Object.assign({}, memory.used)

    function score(key: string): real {
        const [count, day] = used[key] ?? [0, 0];
        return count && count * Math.pow(0.5, (root.today - day) / 30);
    }

    function count(key: string): void {
        const now = Date.now() / 864e5;
        const next = Object.assign({}, used);
        next[key] = [Math.round((score(key) + 1) * 100) / 100, Math.round(now * 100) / 100];
        const keys = Object.keys(next);
        if (keys.length > 400)
            keys.map(k => ({ k, score: score(k) })).sort((a, b) => a.score - b.score).slice(0, 100).forEach(e => delete next[e.k]);
        memory.used = next;
    }

    function forget(): void {
        memory.used = {};
    }

    OptionsFile {
        path: `${Paths.state}/usage.json`

        adapter: JsonAdapter {
            id: memory
            property var used: ({})     // key: [how often, day it was last used]
        }
    }
}

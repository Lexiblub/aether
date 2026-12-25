import Quickshell
import Quickshell.Io
import QtQuick
import qs.services

/** Reads them when the launcher opens, but not more often than every ten minutes. */
Scope {
    id: root

    property var list: []               // { name, address, picture }
    property real readAt: 0
    readonly property bool asked: Visibilities.launcher

    onAskedChanged: {
        if (!asked || Date.now() - readAt < 600000)
            return;
        readAt = Date.now();
        reader.running = true;
    }

    Process {
        id: reader
        command: ["bash", Plugins.path("games", "games.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                // Those with an entry in the menu are there already
                const known = DesktopEntries.applications.values.map(a => a.name.toLowerCase());
                root.list = text.split("\n").filter(l => l).map(l => l.split("\t")).map(f => ({ name: f[0], address: f[1], picture: f[2] })).filter(g => !known.includes(g.name.toLowerCase()));
            }
        }
    }

    function result(game: var, score: real): var {
        return { key: `game:${game.address}`, name: game.name, desc: `Game  ·  ${game.address.split(":")[0]}`, symbol: game.picture ? undefined : "sports_esports", picture: game.picture || undefined, score, run: () => Apps.openWith(game.address) };
    }

    function results(text: string): var {
        if (/^games?$/i.test(text))
            return list.map(g => result(g, 0));
        return Plugins.rank(text, list, g => [g.name]).filter(r => r.score > 480).slice(0, 8).map(r => result(r.item, r.score));
    }
}

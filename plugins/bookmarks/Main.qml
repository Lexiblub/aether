import Quickshell
import Quickshell.Io
import QtQuick
import qs.services

/** Reads them when the launcher opens, but not more often than every ten minutes. */
Scope {
    id: root

    property var list: []               // { name, address }
    property real readAt: 0
    readonly property bool asked: Visibilities.launcher
    readonly property bool often: Plugins.option("bookmarks", "often", false)

    onOftenChanged: readAt = 0
    onAskedChanged: {
        if (!asked || Date.now() - readAt < 600000)
            return;
        readAt = Date.now();
        reader.running = true;
    }

    Process {
        id: reader
        command: ["bash", Plugins.path("bookmarks", "bookmarks.sh"), root.often ? "often" : ""]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = {};
                for (const line of text.split("\n")) {
                    const [name, address] = line.split("\t");
                    if (address && !all[address])
                        all[address] = { name, address, short: address.replace(/^https?:\/\/(www\.)?/, "").replace(/\/$/, "") };
                }
                root.list = Object.values(all);
            }
        }
    }

    function results(text: string): var {
        if (text.length < 2)
            return [];
        return Plugins.rank(text, list, b => [b.name, b.short]).filter(r => r.score > 480).slice(0, 8).map(r => ({
            key: `web:${r.item.address}`, name: r.item.name, desc: r.item.short, symbol: "bookmark", score: r.score - 50, run: () => Apps.openWith(r.item.address),
            more: () => [{ name: "Copy the address", symbol: "content_copy", run: () => Apps.copy(r.item.address) }]
        }));
    }
}

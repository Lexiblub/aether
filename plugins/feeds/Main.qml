import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.utils
import "../../utils/When.js" as When

/** Asks for new headlines now and then. feeds.py reads them. */
Scope {
    id: root

    readonly property var addresses: Plugins.option("feeds", "list", []).map(f => (f.url ?? "").trim()).filter(u => u).map(u => /^https?:\/\//.test(u) ? u : `https://${u}`)
    property var feeds: []              // { address, title, items, problem }
    // { title, link, at, text, feed, address }, the newest first
    readonly property var items: feeds.reduce((all, f) => [...all, ...f.items.map(i => Object.assign({ feed: nameOf(f), address: f.address }, i))], []).sort((a, b) => b.at - a.at)
    readonly property var unread: items.filter(i => !readOnes.has(i.link))
    readonly property var problems: feeds.filter(f => f.problem)
    readonly property bool loading: loader.running

    // The links of those that you have read, as long as their feed still has them
    readonly property var readOnes: new Set(memory.value.read)
    StateFile {
        id: memory
        name: "feeds"
        value: ({ read: [], known: [], at: 0 })
    }

    function nameOf(feed: var): string {
        const own = Plugins.option("feeds", "list", []).find(f => f.url && feed.address.endsWith(f.url.trim()))?.name;
        return own || feed.title || feed.address.replace(/^https?:\/\/(www\.)?/, "").split("/")[0];
    }

    function mark(links: var, read: bool): void {
        const set = new Set(memory.value.read);
        links.forEach(l => read ? set.add(l) : set.delete(l));
        memory.save(Object.assign({}, memory.value, { read: [...set] }));
    }
    function open(item: var): void {
        mark([item.link], true);
        Apps.openWith(item.link);
    }

    onAddressesChanged: {
        known.start("known");
        Qt.callLater(() => regular.now());
    }
    Regularly {
        id: regular
        active: root.addresses.length > 0
        minutes: Plugins.option("feeds", "every", 60)
        last: memory.value.at
        onDue: root.load()
    }
    function load(): void {
        if (addresses.length)
            loader.start("load");
    }

    component Reader: Process {
        property var got: []
        function start(how: string): void {
            command = ["python3", "-I", Plugins.path("feeds", "feeds.py"), how, `${Paths.cache}/feeds`, ...root.addresses];
            running = true;
        }
        onStarted: got = []
        stdout: SplitParser {
            onRead: line => {
                try {
                    got.push(JSON.parse(line));
                } catch (e) {}
            }
        }
    }
    Reader {
        id: known
        onExited: if (!loader.running)
            root.feeds = got
    }
    Reader {
        id: loader
        onExited: code => {
            if (code !== 0)
                return root.feeds = [{ address: "python", title: "", items: [], problem: "python is not installed" }];
            const read = new Set(memory.value.read), before = new Set(memory.value.known), here = new Set();
            const fresh = [];
            for (const feed of got) {
                feed.items.forEach(i => here.add(i.link));
                // Of a feed that is new here, only the first few count as unread
                if (!before.has(feed.address))
                    feed.items.slice(5).forEach(i => read.add(i.link));
                else
                    fresh.push(...feed.items.filter(i => !read.has(i.link) && !root.items.some(old => old.link === i.link)).map(i => Object.assign({ feed: root.nameOf(feed) }, i)));
            }
            memory.save({ read: [...read].filter(l => here.has(l)), known: got.filter(f => before.has(f.address) || f.items.length).map(f => f.address), at: Date.now() });
            root.feeds = got;
            if (fresh.length && Plugins.option("feeds", "tell", false))
                Quickshell.execDetached(["notify-send", "--app-name=News", "--icon=applications-internet", "--", fresh[0].title, fresh.length > 1 ? `${fresh[0].feed}, and ${fresh.length - 1} more` : fresh[0].feed]);
        }
    }

    // ----- where to find it -----

    function results(text: string): var {
        const said = text.match(/^news(\s+(.*))?$/i);
        if (!said)
            return [];
        const found = said[2] ? Plugins.rank(said[2], items, i => [i.title, i.feed]).map(r => r.item) : items;
        return found.slice(0, 40).map((i, n) => ({
            name: i.title, desc: `${i.feed}${i.at ? `  ·  ${When.ago(i.at)}` : ""}`, symbol: readOnes.has(i.link) ? "article" : "newspaper", score: 1500 - n, run: () => open(i),
            more: () => [{ name: "Copy the link", symbol: "content_copy", run: () => Apps.copy(i.link) }]
        }));
    }

    readonly property var actions: [
        { id: "news", name: "News", desc: "The headlines of your feeds", symbol: "newspaper", words: "rss atom feeds headlines", run: () => Visibilities.toggle("feeds", "") },
        { id: "newsRead", name: "Mark all news as read", symbol: "done_all", hidden: !unread.length, run: () => mark(items.map(i => i.link), true) }
    ]
    readonly property var tiles: [
        { id: "feeds", name: "News", icon: () => "newspaper", sub: () => !addresses.length ? "No feeds yet" : unread.length ? `${unread.length} unread` : "All read", on: () => unread.length > 0, run: () => Visibilities.open("feeds", "") }
    ]

    LazyLoader {
        active: Visibilities.current === "feeds"
        FeedsPanel {
            main: root
        }
    }
}

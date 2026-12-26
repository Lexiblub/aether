import Quickshell
import Quickshell.Io
import QtQuick
import qs.services

/** Asks Yahoo Finance once for each name, and only while something shows the prices. */
Scope {
    id: root

    readonly property var symbols: Plugins.option("prices", "list", []).map(e => (e.symbol ?? "").trim().toUpperCase()).filter(s => /^[A-Z0-9.=^-]{1,24}$/.test(s))
    readonly property var names: Plugins.option("prices", "list", []).reduce((all, e) => Object.assign(all, { [(e.symbol ?? "").trim().toUpperCase()]: e.name }), {})
    property var list: []               // { symbol, name, price, before, currency, points }
    property string problem: ""
    property int watchers: 0            // pieces of the bar and widgets
    property real last: 0

    Regularly {
        active: root.watchers > 0 && root.symbols.length > 0
        minutes: Plugins.option("prices", "every", 15)
        last: root.last
        onDue: root.look()
    }
    onSymbolsChanged: {
        if (watchers > 0 || Visibilities.current === "prices")
            look();
    }
    function look(): void {
        if (asker.running || !symbols.length)
            return;
        last = Date.now();
        asker.running = true;
    }
    Process {
        id: asker
        // One connection for all of them. The name comes first, because an error does not have it
        command: ["sh", "-c", `for s; do printf '\\n%s ' "$s"; curl -sS --compressed --max-time 10 --user-agent "Mozilla/5.0 (X11; Linux x86_64)" "https://query1.finance.yahoo.com/v8/finance/chart/$(printf %s "$s" | sed 's/\\^/%5E/; s/=/%3D/')?range=1d&interval=15m" | tr -d '\\n'; done`, "sh", ...root.symbols]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = [];
                for (const line of text.split("\n")) {
                    const at = line.indexOf(" ");
                    if (at < 1)
                        continue;
                    const symbol = line.slice(0, at);
                    try {
                        const r = JSON.parse(line.slice(at + 1)).chart.result[0], m = r.meta;
                        all.push({ symbol, name: root.names[symbol] || m.shortName || m.longName || symbol, price: m.regularMarketPrice, before: m.chartPreviousClose ?? m.previousClose ?? m.regularMarketPrice, currency: m.currency ?? "",
                            points: (r.indicators?.quote?.[0]?.close ?? []).filter(v => typeof v === "number") });
                    } catch (e) {
                        all.push({ symbol, name: root.names[symbol] || symbol, price: NaN, before: NaN, currency: "", points: [] });
                    }
                }
                // Without an answer, the old ones are better than none
                if (all.some(p => !isNaN(p.price)))
                    root.list = all;
                root.problem = all.every(p => isNaN(p.price)) ? "Yahoo Finance does not answer" : "";
            }
        }
    }

    function change(p: var): real {
        return p && p.before ? (p.price - p.before) / p.before * 100 : 0;
    }
    function percent(p: var): string {
        const c = change(p);
        return `${c > 0 ? "+" : c < 0 ? "−" : ""}${Math.abs(c).toFixed(Math.abs(c) < 10 ? 1 : 0)}%`;
    }
    function money(p: var): string {
        if (!p || isNaN(p.price))
            return "?";
        const digits = p.price >= 1000 ? 0 : p.price >= 10 ? 2 : 4;
        const sign = ({ USD: "$", EUR: "€", GBP: "£", JPY: "¥", INR: "₹" })[p.currency];
        const number = Number(p.price).toLocaleString(Qt.locale(), "f", digits);
        return sign ? `${sign}${number}` : p.currency ? `${number} ${p.currency}` : number;
    }

    readonly property var actions: [
        { id: "prices", name: "Prices", desc: symbols.length ? "What you follow" : "Choose some in the settings first", symbol: "trending_up", words: "stocks shares crypto bitcoin currency", run: () => symbols.length ? Visibilities.toggle("prices", "") : Plugins.settings("prices") }
    ]
    LazyLoader {
        active: Visibilities.current === "prices"
        PricesPanel {
            main: root
        }
    }
}

import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.services
import qs.utils
import "../../utils/Calc.js" as Calc
import "../../utils/Fuzzy.js" as Fuzzy
import "../../utils/When.js" as When

/**
 * Where the launcher's results come from.
 *
 * A result has a name and run(), and may have:
 *   desc    a second line
 *   now()   goes before it: how it is at the moment
 *   app, symbol, glyph, picture, image, swatch     what to show in front of it: an icon
 *           name, a Material symbol, a character, a file, an old copy or a color
 *   key     its name in Usage, to put what you use often first
 *   more()  what else can be done with it: a list of results
 *   stay    do not close the launcher
 *   later   run it when the launcher is gone
 *   big     show it larger
 *   score   how well it fits
 */
Scope {
    id: root

    required property string query
    property bool active: false

    readonly property var modes: [
        { key: "", symbol: "search", name: "Everything", hint: "Search apps, settings, windows, or type a sum" },
        { key: "/", symbol: "folder", name: "Files", hint: "Find a file or a folder" },
        { key: ";", symbol: "content_paste", name: "Clipboard", hint: "Search what you copied" },
        { key: ":", symbol: "mood", name: "Emoji", hint: "Search emoji, symbols and text faces" },
        { key: "=", symbol: "calculate", name: "Calculator", hint: "2 + 2,  5 km in miles,  15% of 80,  days until 24 dec" },
        { key: ">", symbol: "bolt", name: "Actions", hint: "Everything Aether can do" },
        { key: "#", symbol: "select_window", name: "Windows", hint: "Go to an open window" },
        { key: "%", symbol: "web_asset", name: "This window", hint: thisWindow.target?.title || "What to do with this window" },
        { key: "?", symbol: "travel_explore", name: "Web", hint: "Search the web, or for example:  yt cats" },
        { key: "$", symbol: "terminal", name: "Command", hint: "Run a command" },
        { key: ",", symbol: "text_snippet", name: "Snippets", hint: "Insert a text you saved" },
        { key: "+", symbol: "package_2", name: "Software", hint: "Find programs to install" },
        { key: "@", symbol: "dns", name: "SSH", hint: "Connect to another computer" }
    ]
    // As a number, because that only counts as a change if it's another one. Else every
    // letter would start two searches
    readonly property int modeIndex: Math.max(0, modes.findIndex(m => m.key && query.startsWith(m.key) && !isColor(query)))
    readonly property var mode: modes[modeIndex]
    readonly property string needle: query.slice(mode.key.length).trim()

    // Only for as long as the launcher is open
    onActiveChanged: {
        if (!active)
            return;
        Windows.refresh(() => thisWindow.find());
        ClipboardSvc.refresh();
        commands.running = true;
    }

    readonly property var results: {
        if (!active)
            return [];
        switch (mode.key) {
        case "/": return findFiles();
        case ";": return findCopied();
        case ":": return findSymbols();
        case "=": return calculate(needle, true);
        case ">": return ranked(Actions.usable(), a => [a.name, a.words, a.desc], actionResult, 0);
        case "#": return ranked(Windows.clients, w => [w.title, w.app], windowResult, 0);
        case "%": return ranked(thisWindow.all, a => [a.name, "", a.desc], a => a, 0);
        case "?": return searchWeb(needle);
        case "$": return runCommand();
        case ",": return ranked(Config.launcher.snippets, s => [s.name, "", s.text], snippetResult, 0);
        case "+": return findPackages();
        case "@": return ranked(hosts.list, h => [h], hostResult, 0);
        }
        return needle ? findAnything() : favorites();
    }

    function ranked(items, keysOf, toResult, atLeast, words): var {
        if (!needle)
            return items.map(i => toResult(i));
        return Fuzzy.rank(needle, items, keysOf, words).filter(r => r.score >= atLeast)
            .map(r => Object.assign(toResult(r.item), { score: r.score }));
    }

    // ----- everything -----

    // Put together once, not for every letter
    readonly property var apps: Apps.all.map(app => ({
        app, words: [app.name, app.genericName, app.keywords.join(" "), app.comment, app.command[0]].map(w => (w ?? "").toLowerCase()), actions: [...app.actions]
    }))

    /** The best first. What you use often counts as a better fit. */
    function byFit(results: var): var {
        results.forEach((r, i) => Object.assign(r, { fit: r.score + Math.min(250, Usage.score(r.key ?? "") * 40), at: i }));
        return results.sort((a, b) => b.fit - a.fit || a.at - b.at);
    }

    function favorites(): var {
        return Apps.byUse(Apps.all, true).map(appResult);
    }

    function findAnything(): var {
        const found = ranked(apps, a => a.words, a => appResult(a.app), 0, 3);
        // Everything else has to fit well, or it would only be in the way
        if (needle.length > 1) {
            const others = [
                ...ranked(Windows.clients, w => [w.title, w.app], windowResult, 500).map(r => Object.assign(r, { score: r.score - 40 })),
                ...ranked(ownCommands, c => [c.name, c.words], commandResult, 400),
                ...ranked(Config.launcher.snippets, s => [s.name], snippetResult, 600).map(r => Object.assign(r, { score: r.score - 80 }))
            ];
            if (Config.launcher.showActions)
                others.push(...ranked(Actions.usable(), a => [a.name, a.words, a.desc], actionResult, 480).map(r => Object.assign(r, { score: r.score - 60 })));
            if (needle.length > 2) {
                for (const { app, actions } of apps) {
                    for (const r of Fuzzy.rank(needle, actions, x => [x.name]).filter(r => r.score > 600))
                        others.push(Object.assign(appResult(app), { name: r.item.name, desc: app.name, run: () => Apps.launch(app, r.item), score: r.score - 200 }));
                }
                others.push(...SettingsIndex.search(needle).slice(0, 4));
            }
            found.push(...others);
        }
        // What an extension found goes to the top, or, with a score, to where it belongs.
        // After a word of its own, such as "pw", nothing else is wanted
        const extra = Plugins.results(needle);
        const alone = extra.filter(r => r.alone);
        if (alone.length)
            return alone;
        const helpers = tools.results(needle);
        found.push(...extra.filter(r => r.score), ...helpers.filter(r => r.score));
        byFit(found);

        const last = [];
        if (/^(https?:\/\/)?([\w-]+\.)+[a-z]{2,}(:\d+)?(\/\S*)?$/i.test(needle))
            last.push({ name: `Open ${needle}`, desc: "Website", symbol: "language", run: () => Apps.openWith(/^https?:/i.test(needle) ? needle : `https://${needle}`) });
        last.push(...searchWeb(needle).slice(0, 1));
        if (Config.ai.enabled)
            last.push({ name: `Ask the assistant: ${needle}`, symbol: "smart_toy", run: () => Visibilities.open("assistant", needle), later: true });
        return [...writeDown(needle), ...helpers.filter(r => !r.score), ...calculate(needle, false), ...colors(), ...extra.filter(r => !r.score), ...found.slice(0, 40), ...last];
    }

    function appResult(app): var {
        return {
            key: `app:${app.id}`, name: app.name, desc: app.comment || app.genericName, app: app.icon || "application-x-executable",
            run: () => Apps.launch(app),
            more: () => Apps.menuFor(app)
        };
    }

    function actionResult(action): var {
        return { key: `action:${action.id}`, name: action.name, desc: action.desc, now: action.now, symbol: action.symbol, later: true, run: () => Actions.run(action.id, "") };
    }

    function windowResult(w): var {
        return {
            name: w.title || w.app, desc: w.minimized ? "Put away" : `Window on workspace ${w.workspace.replace("special:", "")}`, app: Windows.icon(w.app), later: true,
            run: () => Windows.focus(w.address),
            more: () => [
                { name: "Bring it here", symbol: "move_item", later: true, run: () => { Windows.act(w.address, "move", { workspace: Windows.here() }); Windows.focus(w.address); } },
                { name: "Put it away", symbol: "minimize", later: true, run: () => Windows.minimize(w.address) },
                { name: "Close it", symbol: "close", later: true, run: () => Windows.close(w.address) },
                { name: "Force it to quit", desc: "What is not saved gets lost", symbol: "dangerous", later: true, run: () => Windows.kill(w.address) }
            ]
        };
    }

    WindowActions {
        id: thisWindow
    }
    Tools {
        id: tools
    }

    // ----- "timer 10m tea", "todo buy milk", "event tomorrow 15:00 dentist" -----

    function writeDown(text: string): var {
        const off = text.match(/^(?:shut ?down|power ?off|turn off)\s+(\S.*)$/i), then = off ? When.parse(off[1]) : null;
        if (then?.exact && !then.days.length)
            return [{ name: "Shut down", desc: then.length ? `In ${When.duration(then.length)}` : When.describe(then.at), symbol: "power_settings_new", big: true, run: () => Session.powerOffIn(Math.max(1, Math.round((then.at - Date.now()) / 60000))) }];
        const words = text.match(/^(timer|alarm|wake me|remind(?: me)?|event|todo|to do|note)\s+(\S.*)$/i);
        if (!words)
            return [];
        const kind = words[1].toLowerCase(), what = words[2];
        if (/^to ?do$/.test(kind))
            return [{ name: what, desc: "Add to the to-do list", symbol: "add_task", big: true, run: () => Todo.add(what) }];
        if (kind === "note")
            return [{ name: what, desc: "Write it down", symbol: "note_add", big: true, run: () => { Notes.create(); Notes.edit(what); Notes.save(); } }];
        const t = When.parse(what);
        if (!t)
            return [{ name: "When? For example: 10m tea, at 15:30 call Kim, or every 45m drink", symbol: "schedule", stay: true, run: () => {} }];
        const when = t.length ? `in ${When.duration(t.length)}` : t.day && kind === "event" ? `${When.describe(t.at).split(",")[0]}, all day` : When.describe(t.day ? t.at + 9 * 3600000 : t.at);
        const often = t.every ? `, then every ${When.duration(t.every)}` : t.days.length ? `, ${When.dayNames(t.days)}` : "";
        if (kind === "event")
            return [{ name: t.label || "What is it?", desc: `Into the calendar: ${when}${often}`, symbol: "event", big: true, stay: !t.label,
                run: () => { if (t.label) Agenda.add(what, new Date().setHours(0, 0, 0, 0)); } }];
        return [{ name: t.label || (t.length ? "Timer" : "Alarm"), desc: `Rings ${when}${often}`, symbol: t.length ? "timer" : "alarm", big: true, run: () => { Timers.start(what); Indicator.say("timer", when); } }];
    }

    // ----- sums -----

    function calculate(text: string, always: bool): var {
        const a = Calc.answer(text, Rates.rates, new Date());
        if (!a)
            return always && text ? [{ name: "Keep typing…", symbol: "calculate", stay: true, run: () => {} }] : [];
        if (a.needs === "money")
            return Config.launcher.currency ? [{ name: "Fetching the exchange rates…", symbol: "currency_exchange", stay: true, run: () => Rates.refresh() }]
                : always || /\b(in|to)\b/.test(text) ? [{ name: "Turn on currencies", desc: "Asks frankfurter.dev for the exchange rates of the European Central Bank, once a day", symbol: "currency_exchange", stay: true,
                    run: () => Config.launcher.currency = true }] : [];
        const shown = a.date ? Qt.formatDate(a.date, "dddd, d MMMM yyyy") : a.text;
        return [{
            name: shown, desc: a.date && a.text ? `${a.text}  ·  Enter copies it` : `${a.how}  ·  Enter copies it`, symbol: a.date ? "event" : "calculate", big: true,
            run: () => Apps.copy(a.value ?? shown),
            more: () => [
                { name: "Insert it", symbol: "keyboard", run: () => Apps.insert(a.value ?? shown) },
                { name: "Copy the whole sum", symbol: "content_copy", run: () => Apps.copy(`${a.how} = ${shown}`) }
            ]
        }];
    }

    function isColor(text: string): bool {
        return /^#([0-9a-f]{3}|[0-9a-f]{6})$/i.test(text);
    }

    function colors(): var {
        if (!isColor(needle))
            return [];
        const c = Qt.color(needle);
        const n = v => Math.round(v * 255);
        const forms = [c.toString(), `rgb(${n(c.r)}, ${n(c.g)}, ${n(c.b)})`,
            `hsl(${Math.round(Math.max(0, c.hslHue) * 360)}, ${Math.round(c.hslSaturation * 100)}%, ${Math.round(c.hslLightness * 100)}%)`];
        return forms.map(f => ({ name: f, desc: "Color  ·  Enter copies it", swatch: needle, run: () => Apps.copy(f) }));
    }

    // ----- web -----

    readonly property var engines: ({
        g: ["Google", "https://www.google.com/search?q="], ddg: ["DuckDuckGo", "https://duckduckgo.com/?q="],
        yt: ["YouTube", "https://www.youtube.com/results?search_query="], w: ["Wikipedia", "https://en.wikipedia.org/w/index.php?search="],
        aw: ["ArchWiki", "https://wiki.archlinux.org/index.php?search="], aur: ["AUR", "https://aur.archlinux.org/packages?K="],
        gh: ["GitHub", "https://github.com/search?q="], r: ["Reddit", "https://www.reddit.com/search/?q="],
        maps: ["OpenStreetMap", "https://www.openstreetmap.org/search?query="], tr: ["DeepL", "https://www.deepl.com/translator#auto/en/"],
        img: ["Pictures", "https://duckduckgo.com/?iax=images&ia=images&q="], so: ["Stack Overflow", "https://stackoverflow.com/search?q="]
    })

    /** Only opens the browser. Aether itself does not ask the web anything. */
    function searchWeb(text: string): var {
        const result = (name, address, what) => ({ name: what ? `${name}: ${what}` : name, desc: "Opens in the browser", symbol: "travel_explore", run: () => Apps.openWith(address + encodeURIComponent(what)) });
        const words = text.match(/^!?(\S+)\s+(.+)$/);
        const chosen = words ? engines[words[1].toLowerCase()] : null;
        if (chosen)
            return [result(chosen[0], chosen[1], words[2])];
        const own = result("Search the web", Config.launcher.searchUrl, text);
        if (mode.key !== "?")
            return text ? [own] : [];
        return [...(text ? [own] : []), ...Object.keys(engines).map(k => Object.assign(result(engines[k][0], engines[k][1], text), {
            desc: `Type  ${k}  and what you look for`, stay: !text, run: text ? () => Apps.openWith(engines[k][1] + encodeURIComponent(text)) : () => root.suggest(`?${k} `)
        }))];
    }

    signal suggest(string text)

    // ----- commands -----

    function runCommand(): var {
        if (!needle)
            return ownCommands.map(commandResult);
        return [
            { name: needle, desc: "Run in a terminal", symbol: "terminal", run: () => Apps.terminal(["bash", "-c", needle], true) },
            { name: needle, desc: "Run without a window", symbol: "play_arrow", run: () => Apps.run(["bash", "-c", needle], {}, "") }
        ];
    }

    // Scripts of your own in ~/.config/aether/commands. Lines such as "# name: Back up"
    // at the top say how they are shown.
    property var ownCommands: []

    function commandResult(c): var {
        return { key: `command:${c.path}`, name: c.name, desc: c.desc || "Your own command", symbol: c.icon || "code", later: true,
            run: () => c.terminal ? Apps.terminal([c.path], true) : Apps.run([c.path], {}, "") };
    }

    Process {
        id: commands
        command: ["sh", "-c", 'cd "$1" 2>/dev/null || exit 0; for f in *; do [ -f "$f" ] && [ -x "$f" ] || continue; printf "=%s\\n" "$f"; head -n 12 "$f" | sed -n "s/^# *\\(name\\|desc\\|icon\\|words\\|terminal\\): */\\1:/p"; done',
            "sh", `${Paths.config}/commands`]
        stdout: StdioCollector {
            onStreamFinished: root.ownCommands = text.split(/^=/m).slice(1).map(block => {
                const [file, ...lines] = block.trim().split("\n");
                const said = {};
                for (const l of lines)
                    said[l.slice(0, l.indexOf(":"))] = l.slice(l.indexOf(":") + 1).trim();
                return { path: `${Paths.config}/commands/${file}`, name: said.name || file.replace(/\.\w+$/, "").replace(/[-_]/g, " "),
                    desc: said.desc ?? "", icon: said.icon ?? "", words: said.words ?? "", terminal: /^(yes|true)$/i.test(said.terminal ?? "") };
            })
        }
    }

    // ----- text to insert -----

    function snippetResult(s): var {
        const fill = () => s.text.replace(/\{date\}/g, Qt.formatDate(new Date(), Qt.DefaultLocaleShortDate)).replace(/\{time\}/g, Qt.formatTime(new Date(), "HH:mm"));
        return { key: `snippet:${s.name}`, name: s.name, desc: s.text.replace(/\s+/g, " "), symbol: "text_snippet", run: () => Apps.insert(fill()),
            more: () => [{ name: "Only copy it", symbol: "content_copy", run: () => Apps.copy(fill()) }] };
    }

    function findCopied(): var {
        return ranked(ClipboardSvc.entries, e => [e.preview], e => ({
            name: e.isImage ? "Picture" : e.preview, desc: e.isImage ? e.preview.replace(/^\[\[ binary data |\]\]$/g, "") : "", symbol: e.pinned ? "keep" : e.isImage ? "image" : "notes",
            image: e.isImage ? e.id : 0,
            look: "",
            lookCopy: e.id,
            run: () => ClipboardSvc.copy(e, true),
            more: () => [
                { name: "Only copy it", symbol: "content_copy", run: () => ClipboardSvc.copy(e, false) },
                ...(e.isImage || e.pinned ? [] : [{ name: "Keep it at the top", desc: "Even after wiping the history", symbol: "keep", stay: true, run: () => ClipboardSvc.pin(e) }]),
                { name: e.pinned ? "Do not keep it any more" : "Forget it", symbol: "delete", stay: true, run: () => ClipboardSvc.remove(e) }
            ]
        }), 0).slice(0, 100);
    }

    // The list is large, so it is only in memory while someone looks at it
    LazyLoader {
        id: symbols
        active: root.active && root.mode.key === ":"

        FileView {
            readonly property var list: text().split("\n").filter(l => l).map(l => l.split("\t"))
            path: `${Paths.data}/data/symbols.tsv`
            blockLoading: true
        }
    }

    // About what people use most, the first one most of all, and then what they often look for
    readonly property var popular: "😂 ❤️ 🤣 👍 😭 🙏 😘 🥰 😍 😊 🎉 😁 💕 🥺 😅 🔥 ☺️ 🤦 ♥️ 🤷 🙄 😆 🤗 😉 🎂 🤔 👏 🙂 😳 🥳 😎 👌 💜 😔 💪 ✨ 💖 👀 😋 😏 😢 👉 💗 😩 💯 🌹 💞 🎈 💙 😃 😡 💐 😜 🙈 🤞 😄 🤤 🙌 🤪 ❣️ 😀 💋 💀 👇 💔 😌 💓 🤩 🙃 😬 😱 😴 🤭 😐 🌞 😒 😇 🌸 😈 🎶 ✌️ 🎊 🥵 😞 💚 ☀️ 🖤 💰 😚 👑 🎁 💥 🙋 ☹️ 😑 🥴 👈 💩 ✅ 👋 🚗 ☕ 🍕 🍺 🍷 🐶 🐱 ⭐ ✔️ ❌ ⚠️ ➡️ ⬅️ ⬆️ ⬇️ 📅 📞 🏠 ✈️ 🌍 🌙 ❄️ 🍀 🌊 🎵 📷 💻 📧 🔑 💡 🔒 🚀 ⏰ 📌".split(" ").reduce((all, glyph, i) => Object.assign(all, { [glyph]: i }), {})

    function findSymbols(): var {
        const all = symbols.item?.list ?? [];
        const toResult = ([glyph, name]) => ({ key: `symbol:${glyph}`, name, glyph, run: () => { Usage.count(`symbol:${glyph}`); Apps.insert(glyph); },
            more: () => [{ name: "Only copy it", symbol: "content_copy", run: () => Apps.copy(glyph) }] });
        if (needle) {
            // "car" is a car, not a carrot. And of several, the popular ones come first
            const word = ` ${needle.toLowerCase()}`;
            return byFit(Fuzzy.rank(needle, all, s => [s[1], s[2]]).map(({ item, score }) => {
                const at = popular[item[0]], name = ` ${item[1].toLowerCase()} `;
                const fit = name.includes(word) && at !== undefined ? 1050 - at / 4
                    : name.includes(`${word} `) ? 915 : ` ${item[2]} `.includes(`${word} `) ? at === undefined ? 905 : 940 - at / 5 : 0;
                return Object.assign(toResult(item), { score: Math.max(score, fit) });
            })).slice(0, 60);
        }
        const used = all.map(s => ({ s, score: Usage.score(`symbol:${s[0]}`) })).filter(e => e.score > 0).sort((a, b) => b.score - a.score).map(e => e.s);
        const known = all.filter(s => s[0] in popular).sort((a, b) => popular[a[0]] - popular[b[0]]);
        return [...new Set([...used.slice(0, 24), ...known, ...all.slice(0, 200)])].map(toResult);
    }

    // ----- files -----

    property list<string> files: []

    onNeedleChanged: {
        if (mode.key === "/" || mode.key === "+")
            pause.restart();
    }

    Timer {
        id: pause
        interval: 160       // until you stop typing for a moment
        onTriggered: {
            if (root.mode.key === "/") {
                fileSearch.running = false;
                fileSearch.running = true;
            } else if (root.mode.key === "+") {
                packageSearch.running = false;
                packageSearch.running = root.needle.length > 1;
            }
        }
    }

    Connections {
        target: root
        function onModeChanged(): void {
            root.files = [];
            root.packages = [];
            pause.restart();
        }
    }

    Process {
        id: fileSearch
        command: [`${Paths.scripts}/find-files.sh`, root.needle]
        stdout: StdioCollector {
            onStreamFinished: root.files = text.split("\n").filter(l => l)
        }
    }

    function findFiles(): var {
        const words = needle.slice(needle.lastIndexOf("/") + 1);
        const name = path => path.replace(/\/$/, "").split("/").pop();
        const list = words ? Fuzzy.rank(words, files, f => [name(f)]).map(r => r.item) : files;
        return list.slice(0, 80).map(path => {
            const isFolder = path.endsWith("/");
            const picture = /\.(png|jpe?g|webp|gif|svg|bmp)$/i.test(path);
            const folder = path.replace(/[^\/]+\/?$/, "");
            const program = /\.appimage$/i.test(path);
            return {
                look: path,
                menu: program,      // Enter shows what there is to do with it
                name: name(path), desc: Paths.shortenHome(folder), symbol: picture ? undefined : isFolder ? "folder" : Icons.file(path.split(".").pop()), picture: picture ? path : undefined,
                run: () => Apps.openWith(path),
                more: () => [
                    ...(program ? [
                        { name: "Add it to the apps", desc: "Moves it to ~/Applications, and the launcher shows it like the others", symbol: "library_add", run: () => Apps.addAppImage(path) },
                        { name: "Only start it", desc: "This is a program. Start it if you know where it comes from", symbol: "play_arrow", run: () => Apps.run(["sh", "-c", 'chmod u+x -- "$1" && exec "$1"', "sh", path], {}, "") }
                    ] : []),
                    ...Plugins.forFile(path),
                    { name: "Open its folder", symbol: "folder_open", run: () => Apps.openWith(folder) },
                    { name: "Open a terminal there", symbol: "terminal", run: () => Apps.terminalIn(isFolder ? path : folder) },
                    { name: "Copy its path", symbol: "content_copy", run: () => Apps.copy(path) },
                    ...(isFolder ? [] : [{ name: "Check it", desc: "Copies its SHA-256 checksum. If you copied one from a web page, tells if it fits", symbol: "fact_check", run: () => tools.checksum(path) }]),
                    { name: "Copy the file", desc: "To paste it in a file manager or a chat", symbol: "file_copy", run: () => Quickshell.execDetached(["sh", "-c", 'printf %s "$1" | wl-copy --type text/uri-list', "sh", Paths.url(path)]) }
                ]
            };
        });
    }

    // ----- software -----

    property var packages: []

    Process {
        id: packageSearch
        environment: ({ LC_ALL: "C.UTF-8" })
        command: ["pacman", "-Ss", "--color", "never", "--", ...root.needle.split(/\s+/)]
        stdout: StdioCollector {
            // "extra/foot 1.25.0-1 (group) [installed]" and then the description on a line of its own
            onStreamFinished: {
                const lines = text.split("\n");
                const list = [];
                for (let i = 0; i + 1 < lines.length; i += 2) {
                    const m = lines[i].match(/^(\S+?)\/(\S+) (\S+)(.*)$/);
                    if (m)
                        list.push({ repo: m[1], name: m[2], version: m[3], installed: m[4].includes("[installed"), desc: lines[i + 1].trim() });
                }
                root.packages = list;
            }
        }
    }

    function findPackages(): var {
        if (needle.length < 2)
            return [];
        const found = Fuzzy.rank(needle, packages, p => [p.name, "", p.desc]).slice(0, 60).map(({ item: p }) => ({
            name: `${p.name}${p.installed ? "  ✓" : ""}`, desc: p.desc, symbol: p.installed ? "deployed_code" : "download",
            run: () => Apps.terminal(p.installed ? ["pacman", "-Qi", p.name] : ["sudo", "pacman", "-S", "--needed", p.name], true),
            more: () => [
                p.installed ? { name: "Remove it", desc: "And what only it needed", symbol: "delete", run: () => Apps.terminal(["sudo", "pacman", "-Rs", p.name], true) }
                    : { name: "Install it", desc: `${p.version} from ${p.repo}`, symbol: "download", run: () => Apps.terminal(["sudo", "pacman", "-S", "--needed", p.name], true) },
                { name: "Look at it on the web", symbol: "language", run: () => Apps.openWith(`https://archlinux.org/packages/?name=${encodeURIComponent(p.name)}`) }
            ]
        }));
        found.push({ name: `Search the AUR for ${needle}`, desc: "Packages by other people, in the browser", symbol: "travel_explore",
            run: () => Apps.openWith(`https://aur.archlinux.org/packages?K=${encodeURIComponent(needle)}`) });
        return found;
    }

    // ----- other computers -----

    FileView {
        id: hosts
        readonly property list<string> list: loaded ? (text().match(/^\s*Host\s+.+$/gim) ?? []).join(" ").split(/\s+/).filter(h => h && !/^host$/i.test(h) && !/[*?!]/.test(h)) : []
        path: root.mode.key === "@" ? `${Paths.home}/.ssh/config` : ""
        printErrors: false
    }

    function hostResult(host): var {
        return { key: `ssh:${host}`, name: host, desc: "Connect in a terminal", symbol: "dns", run: () => { Usage.count(`ssh:${host}`); Apps.terminal(["ssh", host], false); } };
    }
}

import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import "../../utils/When.js" as When

/** Asks for notifications now and then. github.sh does it. */
Scope {
    id: root

    readonly property string server: Plugins.option("github", "server", "").trim().replace(/^https?:\/\//, "").replace(/\/.*$/, "") || "github.com"
    property var list: []               // { id, title, kind, repo, why, at, page }, the newest first
    property string problem: ""
    property bool keyless: false        // no key, or a wrong one. Then it doesn't ask again by itself
    property string changed: ""         // what the server said, for "is there anything new?"
    property bool asked: false
    readonly property bool looking: looker.running
    property var seen: new Set()

    onServerChanged: again()
    function again(): void {
        list = [];
        changed = "";
        asked = keyless = false;
        seen = new Set();
        look();
    }

    function look(): void {
        looker.command = [Plugins.path("github", "github.sh"), "look", server, changed];
        looker.running = true;
    }
    Regularly {
        id: regular
        active: !root.keyless
        minutes: Plugins.option("github", "every", 5)
        onDue: root.look()
    }

    Process {
        id: looker
        stdout: StdioCollector {
            id: answer
        }
        onExited: code => {
            const lines = answer.text.split("\n");
            root.keyless = code === 21 || code === 22;
            root.problem = code === 0 || code === 10 ? "" : ({ 21: "It needs a key", 22: `${root.server} refuses the key`, 127: "It needs curl and jq" })[code] ?? "It does not answer";
            const changed = lines.find(l => l.startsWith("changed\t"))?.slice(8) ?? "";
            if (changed)
                root.changed = changed;
            if (code !== 0)
                return;
            try {
                root.list = JSON.parse(lines.find(l => l[0] === "[") ?? "[]").map(n => Object.assign(n, { at: Date.parse(n.at), page: root.pageOf(n) })).sort((a, b) => b.at - a.at);
            } catch (e) {
                return root.problem = "The answer makes no sense";
            }
            const fresh = root.list.filter(n => !root.seen.has(`${n.id} ${n.at}`));
            fresh.forEach(n => root.seen.add(`${n.id} ${n.at}`));
            if (root.asked && fresh.length && Plugins.option("github", "tell", true))
                teller.createObject(root, { one: fresh.length === 1 ? fresh[0] : null, title: fresh.length === 1 ? fresh[0].title : `${fresh.length} new notifications`, text: fresh.length === 1 ? root.about(fresh[0]) : [...new Set(fresh.map(n => n.repo))].slice(0, 4).join(", ") });
            root.asked = true;
        }
    }

    /** The page for people. GitHub only gives the address for programs. */
    function pageOf(one: var): string {
        if (one.page)
            return one.page;
        const home = one.home || `https://${server}/${one.repo}`;
        const said = (one.api ?? "").match(/\/(pulls|issues|commits|discussions)\/(\w+)$/);
        if (said)
            return `${home}/${({ pulls: "pull", commits: "commit" })[said[1]] ?? said[1]}/${said[2]}`;
        return home + (({ CheckSuite: "/actions", Release: "/releases", Discussion: "/discussions" })[one.kind] ?? "");
    }
    function about(one: var): string {
        const why = ({ review_requested: "asks for your review", mention: "mentions you", team_mention: "mentions your team", assign: "is yours", author: "you started it", comment: "you wrote there", ci_activity: "a run ended", state_change: "you changed it", security_alert: "a security problem" })[one.why] ?? "";
        return [one.repo, why].filter(t => t).join("  ·  ");
    }
    function symbol(one: var): string {
        return ({ PullRequest: "merge", Pull: "merge", Issue: "adjust", Release: "new_releases", Discussion: "forum", CheckSuite: "play_circle", Commit: "commit" })[one.kind] ?? "notifications";
    }

    // ----- read -----

    function markRead(id: string): void {
        list = id === "all" ? [] : list.filter(n => n.id !== id);
        reader.createObject(root, { id });
    }
    function open(one: var): void {
        Apps.openWith(one.page);
        markRead(one.id);
    }
    Component {
        id: reader
        Process {
            property string id
            running: true
            command: [Plugins.path("github", "github.sh"), "read", root.server, id]
            onExited: code => {
                if (code !== 0) {
                    Indicator.say("error", "The server still counts it as unread");
                    root.changed = "";
                }
                destroy();
            }
        }
    }

    Component {
        id: teller
        Process {
            id: told
            property var one: null
            property string title
            property string text
            running: true
            command: ["timeout", "1h", "notify-send", `--app-name=${root.server === "github.com" ? "GitHub" : root.server}`, "--icon=applications-development", "--action=default=Open", ...(one ? ["--action=read=Mark as read"] : []), "--", title, text]
            stdout: StdioCollector {
                onStreamFinished: {
                    const choice = text.trim();
                    if (choice === "read")
                        root.markRead(told.one.id);
                    else if (choice && told.one)
                        root.open(told.one);
                    else if (choice)
                        Visibilities.open("github", "");
                }
            }
            onExited: destroy()
        }
    }

    // ----- where to find it -----

    function results(text: string): var {
        return /^(github|codeberg)$/i.test(text) ? list.map((n, i) => ({
            name: n.title, desc: `${about(n)}  ·  ${When.ago(n.at)}`, symbol: symbol(n), score: 1500 - i, run: () => open(n),
            more: () => [{ name: "Mark as read", symbol: "done", run: () => markRead(n.id) }]
        })) : [];
    }
    readonly property var actions: [
        { id: "github", name: "GitHub notifications", desc: list.length ? `${list.length} unread` : "None", symbol: "code", words: "codeberg forgejo gitea issues pull requests", run: () => Visibilities.toggle("github", "") }
    ]
    readonly property var tiles: [
        { id: "github", name: "GitHub", icon: () => "code", sub: () => problem || (list.length ? `${list.length} unread` : "Nothing new"), on: () => list.length > 0, run: () => Visibilities.open("github", "") }
    ]

    LazyLoader {
        active: Visibilities.current === "github"
        GithubPanel {
            main: root
        }
    }
}

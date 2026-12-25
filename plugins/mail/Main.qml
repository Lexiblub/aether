import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.utils
import "../../utils/When.js" as When

/** Asks for unread mails now and then. mail.py does it, and changes nothing in the mailbox unless you mark something as read. */
Scope {
    id: root

    // What people don't have to look up: [server, page in the web]
    readonly property var known: ({
        "gmail.com": ["imap.gmail.com", "https://mail.google.com"], "googlemail.com": ["imap.gmail.com", "https://mail.google.com"],
        "gmx.net": ["imap.gmx.net", "https://www.gmx.net"], "gmx.de": ["imap.gmx.net", "https://www.gmx.net"], "gmx.at": ["imap.gmx.net", "https://www.gmx.at"], "gmx.ch": ["imap.gmx.net", "https://www.gmx.ch"], "gmx.com": ["imap.gmx.com", "https://www.gmx.com"],
        "web.de": ["imap.web.de", "https://web.de"], "t-online.de": ["secureimap.t-online.de", "https://email.t-online.de"], "freenet.de": ["mx.freenet.de", "https://email.freenet.de"],
        "posteo.de": ["posteo.de", "https://posteo.de"], "mailbox.org": ["imap.mailbox.org", "https://mailbox.org"], "fastmail.com": ["imap.fastmail.com", "https://app.fastmail.com"], "zoho.com": ["imap.zoho.com", "https://mail.zoho.com"],
        "icloud.com": ["imap.mail.me.com", "https://www.icloud.com/mail"], "me.com": ["imap.mail.me.com", "https://www.icloud.com/mail"], "mac.com": ["imap.mail.me.com", "https://www.icloud.com/mail"],
        "yahoo.com": ["imap.mail.yahoo.com", "https://mail.yahoo.com"], "yahoo.de": ["imap.mail.yahoo.com", "https://mail.yahoo.com"], "aol.com": ["imap.aol.com", "https://mail.aol.com"],
        "proton.me": ["127.0.0.1:1143", "https://mail.proton.me"], "protonmail.com": ["127.0.0.1:1143", "https://mail.proton.me"], "pm.me": ["127.0.0.1:1143", "https://mail.proton.me"]
    })
    readonly property var accounts: Plugins.option("mail", "accounts", []).filter(a => a.user).map(a => ({ user: a.user.trim(), server: (a.server ?? "").trim() || serverOf(a.user) }))
    property var boxes: ({})            // { user: { unread, mails, problem, wait: not again by itself, worked: once at least } }
    readonly property int unread: accounts.reduce((sum, a) => sum + (boxes[a.user]?.unread ?? 0), 0)
    // { user, number, age, from, address, subject, at }, the newest first
    readonly property var mails: accounts.reduce((all, a) => [...all, ...(boxes[a.user]?.mails ?? []).map(m => Object.assign({ user: a.user }, m))], []).sort((a, b) => b.at - a.at)
    readonly property var problems: accounts.filter(a => boxes[a.user]?.problem).map(a => ({ user: a.user, text: boxes[a.user].problem }))
    readonly property bool looking: asker.running
    property var seen: new Set()        // so that each one is told only once

    function domain(user: string): string {
        return user.trim().split("@").pop().toLowerCase();
    }
    function serverOf(user: string): string {
        return known[domain(user)]?.[0] ?? `imap.${domain(user)}`;
    }

    // ----- ask -----

    property var todo: []               // { what, account, number }

    /** 'asked' = by you, so also those whose password was wrong. */
    function look(asked: bool): void {
        todo = [...todo.filter(t => t.what !== "look"), ...accounts.filter(a => asked || !boxes[a.user]?.wait).map(account => ({ what: "look", account }))];
        next();
    }
    function markRead(mail: var): void {
        const account = accounts.find(a => a.user === mail.user);
        const box = boxes[mail.user];
        // Shows it at once. The answer of the server comes a moment later
        boxes = Object.assign({}, boxes, { [mail.user]: Object.assign({}, box, { unread: Math.max(0, box.unread - 1), mails: box.mails.filter(m => m.number !== mail.number) }) });
        todo = [...todo, { what: "read", account, number: mail.number }];
        next();
    }
    function markAll(): void {
        todo = [...todo, ...accounts.filter(a => boxes[a.user]?.unread).map(account => ({ what: "read", account, number: "all" }))];
        next();
    }

    function next(): void {
        if (asker.running || !todo.length)
            return;
        const [now, ...rest] = todo;
        todo = rest;
        asker.user = now.account.user;
        asker.command = ["python3", "-I", Plugins.path("mail", "mail.py"), now.what, `${Paths.scripts}/secret.sh`, now.account.server, now.account.user, ...(now.number ? [now.number] : [])];
        asker.running = true;
    }

    Process {
        id: asker
        property string user: ""
        stdout: StdioCollector {
            id: answer
        }
        onExited: code => {
            let box = { problem: code === 127 ? "python is not installed" : "It did not work" };
            try {
                box = JSON.parse(answer.text);
            } catch (e) {}
            const old = root.boxes[user];
            // Without an answer, what was there stays
            root.boxes = Object.assign({}, root.boxes, { [user]: Object.assign({ unread: old?.unread ?? 0, mails: old?.mails ?? [], wait: false, worked: old?.worked || !box.problem }, box) });
            if (!box.problem)
                root.tell(user, box.mails, old?.worked === true);
            else if (box.wait && old?.problem !== box.problem)
                Quickshell.execDetached(["notify-send", "--app-name=Mail", "--icon=dialog-warning", "--", user, `${box.problem}. Look into Settings, Extensions, Mail`]);
            root.next();
        }
    }

    Regularly {
        id: regular
        active: root.accounts.length > 0
        minutes: Plugins.option("mail", "every", 5)
        onDue: root.look(false)
    }
    onAccountsChanged: soon.restart()
    Timer {
        // While you are still typing the address, nobody is asked
        id: soon
        interval: 3000
        onTriggered: if (Network.connected)
            root.look(true)
    }

    // ----- tell -----

    function tell(user: string, mails: var, later: bool): void {
        const key = m => `${user} ${m.age} ${m.number}`;
        const fresh = mails.filter(m => !seen.has(key(m)));
        fresh.forEach(m => seen.add(key(m)));
        if (!later || !Plugins.option("mail", "tell", true))
            return;
        if (fresh.length > 3)
            teller.createObject(root, { title: `${fresh.length} new mails`, text: [...new Set(fresh.map(m => m.from))].slice(0, 4).join(", ") });
        else
            fresh.forEach(m => teller.createObject(root, { mail: Object.assign({ user }, m), title: m.from, text: m.subject || "Without a subject" }));
    }
    Component {
        id: teller
        Process {
            id: told
            property var mail: null
            property string title
            property string text
            running: true
            command: ["timeout", "1h", "notify-send", "--app-name=Mail", "--icon=mail-unread", "--action=default=Open", ...(mail ? ["--action=read=Mark as read"] : []), "--", title, text.replace(/&/g, "&amp;").replace(/</g, "&lt;")]
            stdout: StdioCollector {
                onStreamFinished: {
                    if (text.trim() === "read")
                        root.markRead(told.mail);
                    else if (text.trim())
                        root.open(told.mail?.user ?? "");
                }
            }
            onExited: destroy()
        }
    }

    /** Your mail program, or the page of the service. */
    function open(user: string): void {
        const how = Plugins.option("mail", "opens", "").trim();
        const page = known[domain(user || accounts[0]?.user || "")]?.[1] ?? "";
        if (/^https?:/.test(how))
            Apps.openWith(how);
        else if (how)
            Quickshell.execDetached(how.split(/\s+/));
        else if (page && !program.found)
            Apps.openWith(page);
        else
            Apps.openDefault("x-scheme-handler/mailto");
    }
    Process {
        // A browser also says that it can write mails
        id: program
        property bool found: false
        running: true
        command: ["xdg-mime", "query", "default", "x-scheme-handler/mailto"]
        stdout: StdioCollector {
            onStreamFinished: program.found = text.trim() !== "" && !/firefox|chrom|brave|vivaldi|zen|librewolf|edge|opera/i.test(text)
        }
    }

    // ----- where to find it -----

    function results(text: string): var {
        return /^(e-?)?mails?$/i.test(text) ? mails.map((m, i) => ({
            name: m.subject || "Without a subject", desc: `${m.from}${m.at ? `  ·  ${When.ago(m.at)}` : ""}`, symbol: "mail", score: 1500 - i, run: () => open(m.user),
            more: () => [{ name: "Mark as read", symbol: "mark_email_read", run: () => markRead(m) }]
        })) : [];
    }
    readonly property var actions: [
        { id: "mails", name: "Unread mails", desc: unread ? `${unread}, the newest from ${mails[0]?.from}` : "None", symbol: "mail", words: "email inbox imap", run: () => Visibilities.toggle("mail", "") },
        { id: "mailLook", name: "Look for new mails", symbol: "sync", words: "email inbox check", run: () => look(true) }
    ]
    readonly property var tiles: [
        { id: "mail", name: "Mail", icon: () => problems.length ? "unsubscribe" : unread ? "mark_email_unread" : "mail", sub: () => !accounts.length ? "No mailbox yet" : problems.length ? "Does not work" : unread ? `${unread} unread` : "Nothing new", on: () => unread > 0, run: () => Visibilities.open("mail", "") }
    ]

    LazyLoader {
        active: Visibilities.current === "mail"
        MailPanel {
            main: root
        }
    }
}

import Quickshell
import QtQuick
import qs.config
import qs.services

/**
 * Small helpers in the launcher: "password 20", "qr hello", "roll 2d6", "random 1-100",
 * "choose tea, coffee", "coin", "uuid", "lorem 50", "upper hello", "man tar", "kill firefox",
 * "time in tokyo", "15:00 london in tokyo".
 */
Scope {
    id: root

    property int again: 0           // for another throw. It only has to change

    function chance(from: int, to: int): int {
        return from + Math.floor(Math.random() * (to - from + 1));
    }
    function thrown(name: string, desc: string, symbol: string): var {
        return [{ name, desc: `${desc}  ·  Enter does it again`, symbol, big: true, stay: true, run: () => again++, more: () => [{ name: "Copy it", symbol: "content_copy", run: () => Apps.copy(name) }] }];
    }
    function text(name: string, desc: string, symbol: string): var {
        return [{ name, desc: `${desc}  ·  Enter copies it`, symbol, big: name.length < 60, run: () => Apps.copy(name), more: () => [{ name: "Insert it", symbol: "keyboard", run: () => Apps.insert(name) }] }];
    }

    function results(input: string): var {
        again;
        let m = input.match(/^(?:new )?password(?: (\d{1,3}))?$/i);
        if (m) {
            const length = Math.max(8, Math.min(128, parseInt(m[1] ?? "20")));
            return [{ name: `A new password with ${length} characters`, desc: "Enter copies it. It is not shown, and no clipboard history keeps it", symbol: "password", score: m[1] ? 0 : 450, run: () => password(length) }];
        }
        if (/^uuid$/i.test(input))
            return [{ name: "A new UUID", desc: "Enter copies it", symbol: "tag", run: () => Quickshell.execDetached(["sh", "-c", 'tr -d "\\n" </proc/sys/kernel/random/uuid | wl-copy']) }];
        if (/^((toss|flip)( a)? )?coin$/i.test(input))
            return thrown(chance(0, 1) ? "Heads" : "Tails", "A coin", "toll");
        m = input.match(/^(?:(?:roll|dice|throw)(?: (\d{0,2})d(\d{1,4}))?|(\d{1,2})d(\d{1,4}))$/i);
        if (m) {
            const count = Math.max(1, parseInt(m[1] || m[3] || "1")), sides = Math.max(1, parseInt(m[2] || m[4] || "6"));
            const eyes = Array.from({ length: count }, () => chance(1, sides));
            return thrown(`${eyes.reduce((a, b) => a + b, 0)}`, count > 1 ? eyes.join(" + ") : `1 to ${sides}`, "casino");
        }
        m = input.match(/^random (?:(-?\d{1,9})\s*(?:-|to|\.\.)\s*)?(-?\d{1,9})$/i);
        if (m) {
            const a = parseInt(m[1] ?? "1"), b = parseInt(m[2]);
            return thrown(`${chance(Math.min(a, b), Math.max(a, b))}`, `${Math.min(a, b)} to ${Math.max(a, b)}`, "casino");
        }
        m = input.match(/^(?:choose|pick)\s+(.+)$/i);
        if (m) {
            const things = m[1].split(/\s*,\s*|\s+or\s+/i).filter(t => t);
            if (things.length > 1)
                return thrown(things[chance(0, things.length - 1)], `One of ${things.length}`, "shuffle");
        }
        m = input.match(/^qr(?:\s+(\S.*))?$/i);
        if (m)
            return [{ name: m[1] ? `QR code: ${m[1]}` : "What I copied as a QR code", desc: "For the camera of a phone", symbol: "qr_code", run: () => Visibilities.open("qr", m[1] ?? "") }];
        m = input.match(/^lorem(?: (\d{1,4}))?$/i);
        if (m)
            return text(lorem(parseInt(m[1] ?? "40")), "Text that only fills the space", "notes");
        m = input.match(/^(upper|lower|title|reverse|count|base64|unbase64|urlencode|urldecode|md5)\s+(\S.*)$/i);
        if (m) {
            const done = change(m[1].toLowerCase(), m[2]);
            return done ? text(done, m[1].toLowerCase() === "count" ? "Letters and words" : "Text", "match_case") : [];
        }
        m = input.match(/^man\s+([\w.+:-]+)$/);
        if (m)
            return [{ name: `The manual of ${m[1]}`, symbol: "menu_book", run: () => Apps.terminal(["man", m[1]], false) }];
        m = input.match(/^(?:kill|end|stop)\s+(\S.*)$/i);
        if (m)
            return [{ name: `Find ${m[1]} in the task manager`, desc: "To end it there", symbol: "monitoring", score: 500, run: () => Visibilities.open("tasks", m[1]) }];
        return clock(input);
    }

    // It goes straight into the clipboard, so the shell never knows it
    function password(length: int): void {
        Quickshell.execDetached(["sh", "-c", `
            if ! wl-copy --help 2>&1 | grep -q -- --sensitive; then
                exec notify-send --app-name=Aether --icon=dialog-password -- "No password" "wl-clipboard is too old to keep it out of the clipboard history. Update it first."
            fi
            LC_ALL=C tr -dc 'A-Za-z0-9!#%+:=?@_-' </dev/urandom | head -c "$1" | wl-copy --sensitive`, "sh", `${length}`]);
        Indicator.say("password", "Copied");
    }

    function lorem(count: int): string {
        const words = "lorem ipsum dolor sit amet consectetur adipiscing elit sed do eiusmod tempor incididunt ut labore et dolore magna aliqua ut enim ad minim veniam quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur excepteur sint occaecat cupidatat non proident sunt in culpa qui officia deserunt mollit anim id est laborum".split(" ");
        let out = "";
        for (let i = 0; i < Math.max(1, count); i++) {
            const start = i % 14 === 0, word = words[i % words.length];
            out += (i ? start ? ". " : " " : "") + (start ? word[0].toUpperCase() + word.slice(1) : word);
        }
        return `${out}.`;
    }

    function change(how: string, what: string): string {
        try {
            switch (how) {
            case "upper": return what.toUpperCase();
            case "lower": return what.toLowerCase();
            case "title": return what.toLowerCase().replace(/(^|[\s-])(\S)/g, (_, before, letter) => before + letter.toUpperCase());
            case "reverse": return [...what].reverse().join("");
            case "count": return `${[...what].length} letters, ${what.split(/\s+/).length} words`;
            case "base64": return Qt.btoa(what);
            case "unbase64": return Qt.atob(what);
            case "urlencode": return encodeURIComponent(what);
            case "urldecode": return decodeURIComponent(what);
            case "md5": return Qt.md5(what);
            }
        } catch (e) {}
        return "";
    }

    // ----- what time it is elsewhere -----

    function clock(input: string): var {
        const show = date => Qt.formatTime(date, Config.bar.clock24h ? "HH:mm" : "h:mm AP");
        let m = input.match(/^(?:what )?time (?:is it )?in\s+([a-z][a-z ._\/-]*)$/i);
        if (m) {
            const zone = WorldClocks.find(m[1]);
            if (zone === null)
                return [{ name: "One moment…", symbol: "schedule", stay: true, run: () => {} }];
            if (!zone)
                return [];
            const there = WorldClocks.timeIn(zone, new Date());
            return text(there.time, [WorldClocks.cityOf(zone), there.day, there.ahead ? `${Math.abs(there.ahead)} h ${there.ahead > 0 ? "ahead" : "behind"}` : "like here"].filter(t => t).join(", "), "schedule");
        }
        // "3pm new york in berlin", or without the second place: here
        m = input.match(/^(\d{1,2})(?::(\d\d))?\s*(am|pm)?\s+(?:in\s+)?([a-z][a-z ._\/-]*?)(?:\s+(?:in|to)\s+([a-z][a-z ._\/-]*))?$/i);
        if (!m || !(m[2] || m[3]) || parseInt(m[1]) > (m[3] ? 12 : 23) || parseInt(m[2] ?? "0") > 59)
            return [];
        const from = WorldClocks.find(m[4]), to = m[5] ? WorldClocks.find(m[5]) : undefined;
        if (from === null)
            return [{ name: "One moment…", symbol: "schedule", stay: true, run: () => {} }];
        const here = -new Date().getTimezoneOffset(), a = WorldClocks.offsets[from], b = to === undefined ? here : WorldClocks.offsets[to];
        if (!from || a === undefined || b === undefined)
            return [];
        const minutes = (parseInt(m[1]) % (m[3] ? 12 : 24) + (/pm/i.test(m[3] ?? "") ? 12 : 0)) * 60 + parseInt(m[2] ?? "0") - a + b;
        const day = Math.floor(minutes / 1440), at = new Date(2000, 0, 1, 0, minutes - day * 1440);
        return text(show(at), `${to ? WorldClocks.cityOf(to) : "Here"}${day < 0 ? ", the day before" : day > 0 ? ", the day after" : ""}, when it is ${show(new Date(2000, 0, 1, 0, minutes - b + a))} in ${WorldClocks.cityOf(from)}`, "schedule");
    }

    // ----- is this file what its page says? -----

    function checksum(path: string): void {
        Quickshell.execDetached(["sh", "-c", `
            say() { notify-send --app-name=Aether --icon="$1" --urgency="$2" -- "$3" "$name"; }
            name="\${1##*/}"
            copied="$(wl-paste --no-newline --type text 2>/dev/null | tr 'A-F' 'a-f' | grep -oE '\\b([0-9a-f]{128}|[0-9a-f]{64}|[0-9a-f]{40}|[0-9a-f]{32})\\b' | head -n 1)"
            case \${#copied} in 128) with=sha512sum ;; 40) with=sha1sum ;; 32) with=md5sum ;; *) with=sha256sum ;; esac
            sum="$($with -- "$1" | tr -d '\\\\' | cut -d ' ' -f 1)"
            [ "$sum" ] || exit
            if [ -z "$copied" ]; then
                printf %s "$sum" | wl-copy
                say dialog-information low "Copied the SHA-256 checksum"
            elif [ "$sum" = "$copied" ]; then say security-high normal "The checksum that you copied fits"
            else say security-low critical "The checksum that you copied does not fit. This is another file"
            fi`, "sh", path]);
        Indicator.say("fact_check", "Reading the file…");
    }
}

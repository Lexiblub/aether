.pragma library

// Reads calendars (.ics files) and works out when things happen, with repeated events,
// exceptions and time zones. Times inside are "wall" times: what a clock on the wall
// shows, stored as if it were UTC. real() turns them into moments.

const DAY = 864e5;
const WEEKDAYS = { SU: 0, MO: 1, TU: 2, WE: 3, TH: 4, FR: 5, SA: 6 };

// ----- reading -----

function unescape(text) {
    return text.replace(/\\n/gi, "\n").replace(/\\([\\;,])/g, "$1");
}

// Hosts of video meetings, and what the rest of the link looks like if it is not the help page
const MEETINGS = [
    [/(^|\.)zoom\.(us|com)$/, /^\/(j|my|w|s|wc)\//], [/(^|\.)teams\.(microsoft|live)\.com$/, /meetup-join|^\/meet\//],
    [/^meet\.google\.com$/, /^\/[a-z]/], [/\.webex\.com$/, /j\.php|^\/(meet|join|wbxmjs)/], [/^discord\.gg$|^join\.skype\.com$|^facetime\.apple\.com$/, /./],
    [/^(meet|jitsi|bbb\d*|conf|conference|call|video)\.|bigbluebutton|(^|\.)(whereby\.com|8x8\.vc|bluejeans\.com|chime\.aws|gotomeeting\.com|talky\.io|jit\.si)$/, /^\/./],
    [/./, /^\/(index\.php\/)?call\/\w+$/]        // Nextcloud Talk
];

/** The link to the video meeting in a text, or "". */
function meetingIn(text) {
    for (let link of text.replace(/&amp;/g, "&").match(/https:\/\/[^\s<>"'\\)\]]+/g) || []) {
        const wrapped = link.match(/safelinks\.protection\.outlook\.com\/.*[?&]url=(https%3A[^&]+)/i);
        if (wrapped)
            link = wrapped[1].replace(/%([0-7][0-9a-f])/gi, (_, code) => String.fromCharCode(parseInt(code, 16)));
        const [, host, path] = link.match(/^https:\/\/([^\/?#]+)(.*)$/) || [];
        if (host && MEETINGS.some(([a, b]) => a.test(host.toLowerCase()) && b.test(path)))
            return link.replace(/[.,;:]+$/, "");
    }
    return "";
}

/** "20261225T090000Z" -> { wall, utc, allDay } */
function time(value) {
    const m = value.match(/^(\d{4})(\d\d)(\d\d)(?:T(\d\d)(\d\d)(\d\d)?(Z)?)?/);
    if (!m)
        return null;
    return { wall: Date.UTC(+m[1], m[2] - 1, +m[3], +(m[4] || 0), +(m[5] || 0), +(m[6] || 0)), utc: !!m[7], allDay: m[4] === undefined };
}

/** "PT1H30M" -> milliseconds */
function duration(value) {
    const m = value.match(/^([+-])?P(?:(\d+)W)?(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?/);
    if (!m)
        return 0;
    const ms = ((+(m[2] || 0) * 7 + +(m[3] || 0)) * 86400 + +(m[4] || 0) * 3600 + +(m[5] || 0) * 60 + +(m[6] || 0)) * 1000;
    return m[1] === "-" ? -ms : ms;
}

function rule(value) {
    const r = {};
    for (const part of value.split(";")) {
        const at = part.indexOf("=");
        r[part.slice(0, at).toUpperCase()] = part.slice(at + 1);
    }
    const numbers = list => list ? list.split(",").map(Number) : null;
    return {
        freq: r.FREQ,
        interval: Math.max(1, +(r.INTERVAL || 1)),
        count: +(r.COUNT || 0),
        until: r.UNTIL ? time(r.UNTIL) : null,
        days: r.BYDAY ? r.BYDAY.split(",").map(d => ({ day: WEEKDAYS[d.slice(-2)], nth: +d.slice(0, -2) || 0 })) : null,
        monthDays: numbers(r.BYMONTHDAY),
        months: numbers(r.BYMONTH),
        position: numbers(r.BYSETPOS),
        weekStart: WEEKDAYS[r.WKST || "MO"]
    };
}

/** { events, zones } of the text of an .ics file. */
function parse(text) {
    const events = [], zones = {};
    const lines = text.replace(/\r\n?/g, "\n").replace(/\n[ \t]/g, "").split("\n");
    const inside = [];
    let event = null, zone = null, change = null;

    for (const line of lines) {
        const colon = valueStart(line);
        if (colon < 0)
            continue;
        const head = line.slice(0, colon), value = line.slice(colon + 1);
        const semi = head.indexOf(";");
        const name = (semi < 0 ? head : head.slice(0, semi)).toUpperCase();

        if (name === "BEGIN") {
            inside.push(value);
            if (value === "VEVENT")
                event = { uid: "", start: 0, end: null, allDay: false, summary: "", location: "", meeting: "", links: "", zone: "", rule: null, except: [], extra: [], instead: null, cancelled: false, alarms: [] };
            else if (value === "VTIMEZONE")
                zone = { id: "", changes: [] };
            else if (zone && (value === "STANDARD" || value === "DAYLIGHT"))
                change = { start: 0, from: 0, to: 0, rule: null, extra: [] };
            continue;
        }
        if (name === "END") {
            inside.pop();
            if (value === "VEVENT" && event) {
                event.meeting = event.meeting || meetingIn(`${event.location}\n${event.summary}\n${event.links}`);
                delete event.links;         // descriptions are long, and nothing shows them
                if (event.start !== null && !event.cancelled || event.instead !== null)
                    events.push(event);
                event = null;
            } else if (value === "VTIMEZONE" && zone) {
                zones[zone.id] = zone;
                zone = null;
            } else if (change && (value === "STANDARD" || value === "DAYLIGHT")) {
                zone.changes.push(change);
                change = null;
            }
            continue;
        }

        if (event && inside[inside.length - 1] === "VALARM") {
            if (name === "TRIGGER" && !/VALUE=DATE-TIME|RELATED=END/i.test(head))
                event.alarms.push(-duration(value));
        } else if (event) {
            const tz = (head.match(/;TZID="?([^";:]+)/i) || [])[1] || "";
            if (name === "SUMMARY") event.summary = unescape(value);
            else if (name === "LOCATION") event.location = unescape(value);
            else if (name === "DESCRIPTION" || name === "URL") event.links += `\n${unescape(value)}`;
            else if (name === "CONFERENCE" || name === "X-GOOGLE-CONFERENCE" || name === "X-MICROSOFT-SKYPETEAMSMEETINGURL")
                event.meeting = /^https:\/\/[^\s<>"'\\]+$/.test(value) ? value : event.meeting;
            else if (name === "UID") event.uid = value;
            else if (name === "STATUS") event.cancelled = value === "CANCELLED";
            else if (name === "RRULE") event.rule = rule(value);
            else if (name === "DURATION") event.length = duration(value);
            else if (name === "DTSTART") {
                const t = time(value);
                event.start = t ? t.wall : null;
                event.allDay = !!t && t.allDay;
                event.zone = t && t.utc ? "UTC" : tz;
            } else if (name === "DTEND") {
                const t = time(value);
                event.end = t;
                event.endZone = t && t.utc ? "UTC" : tz;
            } else if (name === "EXDATE" || name === "RDATE") {
                for (const v of value.split(",")) {
                    const t = time(v);
                    if (t)
                        event[name === "EXDATE" ? "except" : "extra"].push({ wall: t.wall, zone: t.utc ? "UTC" : tz, allDay: t.allDay });
                }
            } else if (name === "RECURRENCE-ID") {
                const t = time(value);
                event.instead = t ? { wall: t.wall, zone: t.utc ? "UTC" : tz, allDay: t.allDay } : null;
            }
        } else if (change) {
            if (name === "DTSTART") change.start = time(value).wall;
            else if (name === "TZOFFSETFROM") change.from = offset(value);
            else if (name === "TZOFFSETTO") change.to = offset(value);
            else if (name === "RRULE") change.rule = rule(value);
            else if (name === "RDATE") change.extra.push(...value.split(",").map(v => time(v).wall));
        } else if (zone && name === "TZID") {
            zone.id = value;
        }
    }
    return { events, zones };
}

/** The colon after the name, not one inside of quotes. */
function valueStart(line) {
    let quoted = false;
    for (let i = 0; i < line.length; i++) {
        if (line[i] === "\"")
            quoted = !quoted;
        else if (line[i] === ":" && !quoted)
            return i;
    }
    return -1;
}

function offset(value) {
    const m = value.match(/^([+-])(\d\d)(\d\d)(\d\d)?/);
    return m ? (m[1] === "-" ? -1 : 1) * (+m[2] * 3600 + +m[3] * 60 + +(m[4] || 0)) * 1000 : 0;
}

// ----- from the clock on the wall to the moment -----

function real(wall, zoneId, zones) {
    if (zoneId === "UTC")
        return wall;
    const zone = zones[zoneId];
    if (zone && zone.changes.length)
        return wall - offsetAt(zone, wall);
    // No zone, or one that the file does not explain: the time here
    const d = new Date(wall);
    return new Date(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate(), d.getUTCHours(), d.getUTCMinutes(), d.getUTCSeconds()).getTime();
}

function offsetAt(zone, wall) {
    let best = -Infinity, result = zone.changes[0].from;
    for (const c of zone.changes) {
        let last = c.start <= wall ? c.start : -Infinity;
        if (c.rule) {
            const year = new Date(wall).getUTCFullYear();
            for (const y of [year, year - 1]) {
                const key = `${y}`;
                c.known = c.known || {};
                if (c.known[key] === undefined) {
                    const dates = repeat(c.start, c.rule, Date.UTC(y, 0, 1), Date.UTC(y + 1, 0, 1), 5);
                    c.known[key] = dates.length ? dates[0] : null;
                }
                const at = c.known[key];
                if (at !== null && at <= wall && at > last)
                    last = at;
            }
        }
        for (const at of c.extra)
            if (at <= wall && at > last)
                last = at;
        if (last > best) {
            best = last;
            result = c.to;
        }
    }
    return result;
}

// ----- repeated events -----

const daysIn = (y, m) => new Date(Date.UTC(y, m + 1, 0)).getUTCDate();

/** The days of a month that a rule means, as numbers of the day. */
function monthDays(r, y, m, usual) {
    const n = daysIn(y, m);
    const first = new Date(Date.UTC(y, m, 1)).getUTCDay();
    let days = null;
    if (r.monthDays)
        days = r.monthDays.map(d => d < 0 ? n + 1 + d : d).filter(d => d >= 1 && d <= n);
    if (r.days) {
        const byDay = [];
        for (const { day, nth } of r.days) {
            const all = [];
            for (let d = 1 + (day - first + 7) % 7; d <= n; d += 7)
                all.push(d);
            if (!nth)
                byDay.push(...all);
            else if (all[nth > 0 ? nth - 1 : all.length + nth])
                byDay.push(all[nth > 0 ? nth - 1 : all.length + nth]);
        }
        days = days ? days.filter(d => byDay.includes(d)) : byDay;
    }
    return days || (usual <= n ? [usual] : []);
}

/** The wall times from 'from' up to 'to' at which something that starts at 'start' repeats. */
function repeat(start, r, from, to, limit) {
    const out = [];
    const s = new Date(start);
    const Y = s.getUTCFullYear(), M = s.getUTCMonth(), D = s.getUTCDate();
    const clock = start - Date.UTC(Y, M, D);
    const midnight = start - clock;
    const until = r.until ? r.until.wall + (r.until.allDay ? DAY - 1 : 0) : Infinity;
    let counted = 0;

    // Far in the past and not counted: begin near the time that is asked for
    const unit = ({ DAILY: DAY, WEEKLY: 7 * DAY, MONTHLY: 28 * DAY, YEARLY: 365 * DAY })[r.freq];
    if (!unit)
        return start >= from && start < to ? [start] : [];
    const longest = ({ DAILY: DAY, WEEKLY: 7 * DAY, MONTHLY: 31 * DAY, YEARLY: 366 * DAY })[r.freq] * r.interval;
    let k = r.count ? 0 : Math.max(0, Math.floor((from - start) / longest) - 1);

    for (let guard = 0; guard < 20000; guard++, k++) {
        let set = [];
        let begin;
        if (r.freq === "DAILY") {
            begin = midnight + k * r.interval * DAY;
            const d = new Date(begin);
            const fits = (!r.months || r.months.includes(d.getUTCMonth() + 1)) && (!r.days || r.days.some(x => x.day === d.getUTCDay()))
                && (!r.monthDays || r.monthDays.includes(d.getUTCDate()) || r.monthDays.includes(d.getUTCDate() - daysIn(d.getUTCFullYear(), d.getUTCMonth()) - 1));
            set = fits ? [begin] : [];
        } else if (r.freq === "WEEKLY") {
            begin = midnight - ((s.getUTCDay() - r.weekStart + 7) % 7) * DAY + k * r.interval * 7 * DAY;
            const days = r.days ? r.days.map(d => d.day) : [s.getUTCDay()];
            for (let i = 0; i < 7; i++) {
                const d = new Date(begin + i * DAY);
                if (days.includes(d.getUTCDay()) && (!r.months || r.months.includes(d.getUTCMonth() + 1)))
                    set.push(d.getTime());
            }
        } else if (r.freq === "MONTHLY") {
            const m = M + k * r.interval;
            const y = Y + Math.floor(m / 12), month = ((m % 12) + 12) % 12;
            begin = Date.UTC(y, month, 1);
            if (!r.months || r.months.includes(month + 1))
                set = monthDays(r, y, month, D).map(d => Date.UTC(y, month, d));
        } else {
            const y = Y + k * r.interval;
            begin = Date.UTC(y, 0, 1);
            if (r.days && !r.months && !r.monthDays) {
                // "The 20th Monday of the year", or every Monday of it
                for (const { day, nth } of r.days) {
                    const all = [];
                    for (let t = begin + ((day - new Date(begin).getUTCDay() + 7) % 7) * DAY; t < Date.UTC(y + 1, 0, 1); t += 7 * DAY)
                        all.push(t);
                    set.push(...(nth ? [all[nth > 0 ? nth - 1 : all.length + nth]].filter(t => t !== undefined) : all));
                }
            } else {
                for (const month of r.months || (r.monthDays ? [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12] : [M + 1]))
                    set.push(...monthDays(r, y, month - 1, D).map(d => Date.UTC(y, month - 1, d)));
            }
        }
        if (begin > to || begin > until)
            break;
        set = set.sort((a, b) => a - b).filter((t, i, all) => i === 0 || t !== all[i - 1]);
        if (r.position)
            set = r.position.map(p => set[p > 0 ? p - 1 : set.length + p]).filter(t => t !== undefined).sort((a, b) => a - b);
        for (const day of set) {
            const at = day + clock;
            if (at < start)
                continue;
            if (at > until || r.count && counted >= r.count)
                return out;
            counted++;
            if (at >= to)
                return out;
            if (at >= from)
                out.push(at);
            if (limit && out.length >= limit)
                return out;
        }
    }
    return out;
}

/**
 * Everything that happens between two moments, in order:
 * { start, end, allDay, summary, location, meeting: the link to join it, uid, repeats, alarms }
 */
function expand(calendar, from, to) {
    const { events, zones } = calendar;
    const out = [];
    const replaced = {};
    for (const e of events)
        if (e.instead)
            replaced[`${e.uid}|${real(e.instead.wall, e.instead.zone, zones)}`] = true;

    for (const e of events) {
        if (e.start === null || e.instead && e.cancelled)
            continue;
        const first = real(e.start, e.zone, zones);
        let length = e.length !== undefined ? e.length : e.end ? real(e.end.wall, e.endZone, zones) - first : e.allDay ? DAY : 0;
        if (e.allDay && e.end)
            length = e.end.wall - e.start;
        const add = wall => {
            const start = real(wall, e.zone, zones);
            // A day can have 23 or 25 hours: count whole days on the wall
            const end = e.allDay ? real(wall + Math.max(DAY, length), "", zones) : start + length;
            if (start < to && (end > from || start >= from))
                out.push({ start, end, allDay: e.allDay, summary: e.summary, location: e.location, meeting: e.meeting, uid: e.uid, repeats: !!e.rule, alarms: e.alarms });
        };
        if (!e.rule && !e.extra.length) {
            if (first < to && first + Math.max(length, 1) > from)
                add(e.start);
            continue;
        }
        const gone = {};
        for (const x of e.except)
            gone[real(x.wall, x.zone || e.zone, zones)] = true;
        const margin = Math.max(length, 0) + 2 * DAY;
        const r = e.rule && e.rule.until && e.rule.until.utc && e.zone !== "UTC"
            ? Object.assign({}, e.rule, { until: { wall: e.rule.until.wall + (e.start - first), allDay: false } }) : e.rule;
        const walls = r ? repeat(e.start, r, from - margin, to + 2 * DAY) : [];
        // The first one counts even if the rule does not fit it
        for (const wall of [e.start, ...e.extra.map(x => x.wall)])
            if (!walls.includes(wall))
                walls.push(wall);
        for (const wall of walls) {
            const at = real(wall, e.zone, zones);
            if (!gone[at] && !replaced[`${e.uid}|${at}`])
                add(wall);
        }
    }
    return out.sort((a, b) => a.start - b.start || b.end - a.end);
}

// ----- writing -----

function stamp(ms, allDay) {
    const d = new Date(ms);
    const two = n => String(n).padStart(2, "0");
    const day = `${d.getFullYear()}${two(d.getMonth() + 1)}${two(d.getDate())}`;
    return allDay ? day : `${day}T${two(d.getHours())}${two(d.getMinutes())}00`;
}

function escape(text) {
    return text.replace(/[\\;,]/g, "\\$&").replace(/\n/g, "\\n");
}

/** An event as text: { uid, start, end, allDay, summary, location, days: every week on these } */
function write(e) {
    const names = ["SU", "MO", "TU", "WE", "TH", "FR", "SA"];
    const kind = e.allDay ? ";VALUE=DATE" : "";
    return ["BEGIN:VEVENT", `UID:${e.uid}`, `DTSTAMP:${new Date().toISOString().replace(/[-:]|\.\d+/g, "")}`,
        `DTSTART${kind}:${stamp(e.start, e.allDay)}`, `DTEND${kind}:${stamp(e.end, e.allDay)}`, `SUMMARY:${escape(e.summary)}`,
        ...(e.location ? [`LOCATION:${escape(e.location)}`] : []),
        ...(e.days && e.days.length ? [`RRULE:FREQ=WEEKLY;BYDAY=${e.days.map(d => names[d]).join(",")}`] : []),
        "END:VEVENT"].map(fold).join("\r\n") + "\r\n";
}

// Lines in these files may not be longer than 75 bytes
function fold(line) {
    const out = [];
    while (line.length > 60) {
        out.push(line.slice(0, 60));
        line = " " + line.slice(60);
    }
    return [...out, line].join("\r\n");
}

function add(file, e) {
    const text = file && /END:VCALENDAR/.test(file) ? file : "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//Aether//EN\r\nEND:VCALENDAR\r\n";
    const at = text.lastIndexOf("END:VCALENDAR");
    return text.slice(0, at) + write(e) + text.slice(at);
}

function remove(file, uid) {
    return file.replace(/BEGIN:VEVENT\r?\n[\s\S]*?END:VEVENT\r?\n/g, block => block.replace(/\r?\n[ \t]/g, "").split(/\r?\n/).includes(`UID:${uid}`) ? "" : block);
}

.pragma library

// Understands times the way people write them: "10m tea", "1h30", "at 15:30 call Kim",
// "tomorrow 9:00 dentist", "every monday 8 gym", "24.12. 18:00 dinner", "every 45m drink".

const MINUTE = 60000, HOUR = 60 * MINUTE, DAY = 24 * HOUR;
const UNITS = { s: 1000, m: MINUTE, h: HOUR, d: DAY };
const DAYS = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"];
const MONTHS = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"];

function clean(text) {
    return text.replace(/\s+/g, " ").trim().replace(/^(to|for|that|about|[-:,])\s+/i, "").replace(/\s+(at|in|on|for)$/i, "").trim();
}

/**
 * { at, length, label, days, exact, day } or null if there is no time in the text.
 *   length   in milliseconds for "10 minutes", 0 for a time of the day
 *   days     [1, 3] = every Monday and Wednesday
 *   every    in milliseconds for "every 45 minutes", else it is missing
 *   day      a day without a time, such as "tomorrow": 'at' is its midnight
 */
function parse(text, from) {
    const now = from || Date.now();
    let rest = ` ${text.trim()} `;
    let found = false;

    function take(pattern) {
        const m = rest.match(pattern);
        if (m)
            rest = rest.replace(m[0], " ");
        return m;
    }

    // ----- again and again: "every 45m", "every half hour", "every 2 days at 9:00" -----
    const often = take(/\severy (?:(half)(?: an)? ?|(\d+(?:[.,]\d+)?) ?)?(m|mins?|minutes?|h|hrs?|hours?|std|d|days|w|weeks?)(?=\s)/i);
    if (often) {
        const unit = { m: MINUTE, h: HOUR, s: HOUR, d: DAY, w: 7 * DAY }[often[3][0].toLowerCase()];
        const count = often[1] ? 0.5 : often[2] ? parseFloat(often[2].replace(",", ".")) : 1;
        const every = unit < DAY ? Math.max(MINUTE, count * unit) : Math.max(1, Math.round(count)) * unit;
        const time = every < DAY ? null : parse(rest, now);
        if (time && time.exact && !time.length && !time.days.length)
            return Object.assign(time, { every });
        return { at: now + every, length: every < DAY ? every : 0, every, label: clean(rest), days: [], exact: true, day: false };
    }

    // ----- how long: "1h30", "1 h 30 min", "90 s", "in 2 days" -----
    const unit = "(d|h|m|s|days?|hours?|hrs?|std|minutes?|mins?|min|seconds?|secs?|sek)";
    const span = take(new RegExp(`\\s(?:in |for )?((?:\\d+(?:[.,]\\d+)?\\s*${unit}\\s*(?:and )?)+)(\\d{1,2}(?=\\s))?(?=\\s|$)`, "i"));
    if (span) {
        let length = 0, last = "";
        const parts = span[1].match(new RegExp(`\\d+(?:[.,]\\d+)?\\s*${unit}`, "gi"));
        for (const part of parts) {
            const m = part.match(/([\d.,]+)\s*([a-z]+)/i);
            last = /^st/i.test(m[2]) ? "h" : m[2][0].toLowerCase();
            length += parseFloat(m[1].replace(",", ".")) * UNITS[last];
        }
        if (span[3])    // the 30 of "1h30"
            length += +span[3] * (last === "h" ? MINUTE : last === "m" ? 1000 : 0);
        if (length > 0)
            return { at: now + length, length, label: clean(rest), days: [], exact: true, day: false };
    }

    // ----- which day -----
    const start = new Date(now);
    let day = new Date(start.getFullYear(), start.getMonth(), start.getDate());
    let days = [], fixed = false;
    let m;
    if (take(/\s(every ?day|daily)(?=\s)/i)) {
        days = [0, 1, 2, 3, 4, 5, 6];
    } else if (take(/\s(on |every )?(weekdays?|workdays?)(?=\s)/i)) {
        days = [1, 2, 3, 4, 5];
    } else if (take(/\s(on |every )?weekends?(?=\s)/i)) {
        days = [0, 6];
    } else if ((m = take(/\severy ((?:(?:sun|mon|tue|wed|thu|fri|sat)[a-z]*(?:,? (?:and )?)?)+)(?=\s)/i))) {
        days = m[1].toLowerCase().match(/sun|mon|tue|wed|thu|fri|sat/g).map(d => DAYS.indexOf(d));
    } else if (take(/\stoday(?=\s)/i)) {
        fixed = true;
    } else if (take(/\s(day after tomorrow)(?=\s)/i)) {
        day.setDate(day.getDate() + 2);
        fixed = true;
    } else if (take(/\stomorrow(?=\s)/i)) {
        day.setDate(day.getDate() + 1);
        fixed = true;
    } else if ((m = take(/\s(\d{4})-(\d{1,2})-(\d{1,2})(?=\s)/))) {
        day = new Date(+m[1], m[2] - 1, +m[3]);
        fixed = true;
    } else if ((m = take(/\s(\d{1,2})\.\s?(\d{1,2})\.(\d{4}|\d{2})?(?=\s)/)) || (m = take(/\s(\d{1,2})\/(\d{1,2})(?:\/(\d{4}))?(?=\s)/))) {
        day = date(m[3], m[2] - 1, +m[1]);
        fixed = true;
    } else if ((m = take(/\s(?:on )?(\d{1,2})(?:st|nd|rd|th|\.)? (jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*(?: (\d{4}))?(?=\s)/i))) {
        day = date(m[3], MONTHS.indexOf(m[2].toLowerCase()), +m[1]);
        fixed = true;
    } else if ((m = take(/\s(?:on )?(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]* (\d{1,2})(?:st|nd|rd|th)?(?:,? (\d{4}))?(?=\s)/i))) {
        day = date(m[3], MONTHS.indexOf(m[1].toLowerCase()), +m[2]);
        fixed = true;
    } else if ((m = take(/\s(?:on |next )?(sun|mon|tue|wed|thu|fri|sat)(?:day|sday|nesday|rsday|urday)?(?=\s)/i))) {
        const ahead = (DAYS.indexOf(m[1].toLowerCase()) - day.getDay() + 7) % 7 || 7;
        day.setDate(day.getDate() + ahead);
        fixed = true;
    }

    function date(year, month, dayOfMonth) {
        const y = year ? (+year < 100 ? 2000 + +year : +year) : start.getFullYear();
        const d = new Date(y, month, dayOfMonth);
        if (!year && d.getTime() + DAY <= now)
            d.setFullYear(y + 1);
        return d;
    }

    // ----- what time: "at 7", "7:30", "15.30", "7 pm" -----
    let minutes = -1;
    if ((m = take(/\s(?:at |by )?(\d{1,2})[:.](\d{2})\s?(am|pm)?(?=\s)/i)) || (m = take(/\s(?:at |by )?(\d{1,2})()\s?(am|pm)(?=\s)/i))
            || (m = take(/\s(?:at|by) (\d{1,2})()()(?=\s)/i)) || (days.length || fixed) && (m = take(/^\s+(\d{1,2})()()(?=\s)/))) {
        let h = +m[1];
        if (/pm/i.test(m[3]) && h < 12)
            h += 12;
        if (/am/i.test(m[3]) && h === 12)
            h = 0;
        if (h < 24 && +(m[2] || 0) < 60)
            minutes = h * 60 + +(m[2] || 0);
    } else if (take(/\s(?:at )?noon(?=\s)/i)) {
        minutes = 720;
    } else if (take(/\s(?:at )?midnight(?=\s)/i)) {
        minutes = 0;
        if (!fixed)
            day.setDate(day.getDate() + 1);
    }

    if (minutes >= 0) {
        let at = place(day, minutes);
        if (days.length) {
            at = next(days, minutes, now);
        } else if (!fixed && at <= now) {
            day.setDate(day.getDate() + 1);
            at = place(day, minutes);
        }
        return { at, length: 0, label: clean(rest), days, exact: true, day: false };
    }
    if (days.length || fixed)
        return { at: day.getTime(), length: 0, label: clean(rest), days, exact: false, day: true };

    // ----- only a number: minutes -----
    if ((m = take(/^\s+(\d{1,4})(?=\s)/)))
        return { at: now + m[1] * MINUTE, length: m[1] * MINUTE, label: clean(rest), days: [], exact: true, day: false };
    return null;
}

function place(day, minutes) {
    return new Date(day.getFullYear(), day.getMonth(), day.getDate(), Math.floor(minutes / 60), minutes % 60).getTime();
}

/** The next time that it is this many minutes past midnight on one of these days. */
function next(days, minutes, from) {
    const d = new Date(from);
    for (let i = 0; i < 9; i++) {
        const day = new Date(d.getFullYear(), d.getMonth(), d.getDate() + i);
        if (days.includes(day.getDay()) && place(day, minutes) > from)
            return place(day, minutes);
    }
    return 0;
}

/** When something comes next that comes every so many milliseconds. */
function again(at, every, from) {
    if (every < DAY)
        return from + every;
    const d = new Date(at);
    while (d.getTime() <= from)
        d.setDate(d.getDate() + Math.round(every / DAY));
    return d.getTime();
}

/** "today, 15:30", "tomorrow, 9:00", "yesterday, 9:00", "Fri 8 Jan, 9:00" */
function describe(at, from) {
    const d = new Date(at), now = new Date(from || Date.now());
    const midnight = t => new Date(t.getFullYear(), t.getMonth(), t.getDate()).getTime();
    const ahead = Math.round((midnight(d) - midnight(now)) / DAY);
    const time = `${d.getHours()}:${String(d.getMinutes()).padStart(2, "0")}`;
    const name = DAYS[d.getDay()][0].toUpperCase() + DAYS[d.getDay()].slice(1);
    const month = MONTHS[d.getMonth()][0].toUpperCase() + MONTHS[d.getMonth()].slice(1);
    return `${ahead === 0 ? "today" : ahead === 1 ? "tomorrow" : ahead === -1 ? "yesterday" : `${name} ${d.getDate()} ${month}`}, ${time}`;
}

/** 5400000 -> "1 h 30 min" */
function duration(ms) {
    const s = Math.max(0, Math.round(ms / 1000));
    const h = Math.floor(s / 3600), min = Math.floor(s / 60) % 60;
    if (s >= 86400)
        return `${Math.floor(s / 86400)} d${h % 24 ? ` ${h % 24} h` : ""}`;
    if (h)
        return `${h} h${min ? ` ${min} min` : ""}`;
    return min ? `${min} min${s % 60 ? ` ${s % 60} s` : ""}` : `${s} s`;
}

/** How long ago something was, in few letters: "now", "5 min", "3 h", "Fri 8 Jan" */
function ago(at) {
    const min = Math.floor((Date.now() - at) / MINUTE);
    return min < 1 ? "now" : min < 60 ? `${min} min` : min < 1440 ? `${Math.floor(min / 60)} h` : describe(at).split(",")[0];
}

/** 95000 -> "1:35" */
function digits(ms) {
    const s = Math.max(0, Math.round(ms / 1000));
    const two = n => String(n).padStart(2, "0");
    return s >= 3600 ? `${Math.floor(s / 3600)}:${two(Math.floor(s / 60) % 60)}:${two(s % 60)}` : `${Math.floor(s / 60)}:${two(s % 60)}`;
}

/** Which days, in few words. */
function dayNames(days) {
    const key = [...days].sort().join("");
    if (key === "0123456")
        return "every day";
    if (key === "12345")
        return "weekdays";
    if (key === "06")
        return "weekends";
    return [...days].sort((a, b) => (a + 6) % 7 - (b + 6) % 7).map(d => DAYS[d][0].toUpperCase() + DAYS[d].slice(1)).join(", ");
}

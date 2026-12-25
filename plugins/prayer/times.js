.pragma library

// When the sun stands where, and what follows from that. After the formulas of the U.S. Naval Observatory.

const names = ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"];

// How far the sun is below the horizon for fajr and isha. isha: minutes after maghrib instead of an angle.
// shift: minutes that this authority adds, in the order of the names
const methods = {
    mwl: { name: "Muslim World League", fajr: 18, isha: 17, shift: [0, 0, 1, 0, 0, 0] },
    diyanet: { name: "Diyanet (Turkey)", fajr: 18, isha: 17, shift: [0, -7, 5, 4, 7, 0] },
    makkah: { name: "Umm al-Qura (Makkah)", fajr: 18.5, after: 90 },
    egypt: { name: "Egypt", fajr: 19.5, isha: 17.5, shift: [0, 0, 1, 0, 0, 0] },
    karachi: { name: "Karachi", fajr: 18, isha: 18, shift: [0, 0, 1, 0, 0, 0] },
    isna: { name: "North America (ISNA)", fajr: 15, isha: 15, shift: [0, 0, 1, 0, 0, 0] },
    france: { name: "France (12°)", fajr: 12, isha: 12 },
    dubai: { name: "Dubai", fajr: 18.2, isha: 18.2, shift: [0, -3, 3, 3, 3, 0] },
    qatar: { name: "Qatar", fajr: 18, after: 90 },
    kuwait: { name: "Kuwait", fajr: 18, isha: 17.5 },
    singapore: { name: "Singapore, Malaysia, Indonesia", fajr: 20, isha: 18, shift: [0, 0, 1, 0, 0, 0] },
    tehran: { name: "Tehran", fajr: 17.7, isha: 14, maghrib: 4.5 },
    jafari: { name: "Jafari (Qom)", fajr: 16, isha: 14, maghrib: 4 }
};

const RAD = Math.PI / 180;
const sin = a => Math.sin(a * RAD), cos = a => Math.cos(a * RAD), tan = a => Math.tan(a * RAD);
const turn = a => ((a % 360) + 360) % 360;

/** Where the sun is, days after noon of 1 January 2000 (UTC): { lean: degrees north, ahead: minutes that a sundial is ahead } */
function sun(days) {
    const g = turn(357.529 + 0.98560028 * days), q = turn(280.459 + 0.98564736 * days);
    const l = turn(q + 1.915 * sin(g) + 0.02 * sin(2 * g)), e = 23.439 - 0.00000036 * days;
    const right = turn(Math.atan2(cos(e) * sin(l), cos(l)) / RAD);
    let ahead = (q - right) * 4;
    if (ahead > 720)
        ahead -= 1440;
    if (ahead < -720)
        ahead += 1440;
    return { lean: Math.asin(sin(e) * sin(l)) / RAD, ahead };
}

/**
 * The six times of a day, in milliseconds since 1970, rounded to minutes.
 * year, month (1 to 12), day: the date at that place. asr: 1, or 2 for Hanafi.
 */
function times(year, month, day, latitude, longitude, method, asr) {
    const how = methods[method] ?? methods.mwl;
    const midnight = Date.UTC(year, month - 1, day);
    const start = (midnight - Date.UTC(2000, 0, 1, 12)) / 86400000;

    // Minutes after midnight UTC. The sun moves on while the day passes, so each one is asked for twice
    const noon = at => 720 - longitude * 4 - sun(start + at / 1440).ahead;
    const height = (angle, before) => {
        let at = noon(720);
        for (let i = 0; i < 3; i++) {
            const { lean } = sun(start + at / 1440);
            const part = (sin(angle) - sin(latitude) * sin(lean)) / (cos(latitude) * cos(lean));
            if (Math.abs(part) > 1)
                return NaN;
            const away = Math.acos(part) / RAD * 4;
            at = noon(at) + (before ? -away : away);
        }
        return at;
    };
    const shadow = length => {
        let at = noon(720);
        for (let i = 0; i < 3; i++) {
            const { lean } = sun(start + at / 1440);
            const angle = Math.atan(1 / (length + tan(Math.abs(latitude - lean)))) / RAD;
            at = noon(at) + Math.acos((sin(angle) - sin(latitude) * sin(lean)) / (cos(latitude) * cos(lean))) / RAD * 4;
        }
        return at;
    };

    const rise = height(-0.833, true), set = height(-0.833, false), middle = noon(noon(720));
    if (isNaN(rise))
        return null;            // the sun does not rise or does not set
    const night = 1440 - (set - rise);
    // Far in the north, summer nights never get dark. Then fajr and isha are a seventh of the night away
    const part = Math.abs(latitude) > 48 ? 1 / 7 : 1 / 2;
    let fajr = height(-how.fajr, true);
    if (isNaN(fajr) || fajr < rise - night * part)
        fajr = rise - night * part;
    const maghrib = how.maghrib ? height(-how.maghrib, false) : set;
    let isha = how.after ? maghrib + how.after : height(-how.isha, false);
    if (!how.after && (isNaN(isha) || isha > set + night * part))
        isha = set + night * part;

    return [fajr, rise, middle, shadow(asr === 2 ? 2 : 1), isNaN(maghrib) ? set : maghrib, isha]
        .map((at, i) => midnight + Math.round(at + (how.shift?.[i] ?? 0)) * 60000);
}

/** The direction to Makkah, in degrees from north. */
function qibla(latitude, longitude) {
    const far = 39.8261 - longitude;
    return turn(Math.atan2(sin(far), cos(latitude) * tan(21.4225) - sin(latitude) * cos(far)) / RAD);
}

const MONTHS = ["Muharram", "Safar", "Rabi al-Awwal", "Rabi al-Thani", "Jumada al-Ula", "Jumada al-Akhira", "Rajab", "Shaban", "Ramadan", "Shawwal", "Dhu al-Qadah", "Dhu al-Hijjah"];

/** The Islamic date by the calculated calendar: { day, month (1 to 12), year, name }. Where people look for the moon, it can differ by a day. */
function hijri(year, month, day) {
    let l = Math.floor(Date.UTC(year, month - 1, day) / 86400000) + 2440588 - 1948440 + 10632;
    const n = Math.floor((l - 1) / 10631);
    l = l - 10631 * n + 354;
    const j = Math.floor((10985 - l) / 5316) * Math.floor(50 * l / 17719) + Math.floor(l / 5670) * Math.floor(43 * l / 15238);
    l = l - Math.floor((30 - j) / 15) * Math.floor(17719 * j / 50) - Math.floor(j / 16) * Math.floor(15238 * j / 43) + 29;
    const m = Math.floor(24 * l / 709);
    return { day: l - Math.floor(709 * m / 24), month: m, year: 30 * n + j - 30, name: MONTHS[m - 1] };
}

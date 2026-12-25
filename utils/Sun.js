.pragma library

const rad = Math.PI / 180;
const sin = d => Math.sin(d * rad), cos = d => Math.cos(d * rad);

/**
 * When the sun rises and sets on this day, in milliseconds since 1970: { rise, set }.
 * { night: true } or { day: true } where it does not do that for a while. Good to about two minutes.
 */
function times(date, latitude, longitude) {
    const noon = new Date(date.getFullYear(), date.getMonth(), date.getDate(), 12).getTime();
    const n = Math.round(noon / 864e5 + 2440587.5 - 2451545);
    const mean = n - longitude / 360;
    const m = (357.5291 + 0.98560028 * mean) % 360;
    const l = (m + 1.9148 * sin(m) + 0.02 * sin(2 * m) + 0.0003 * sin(3 * m) + 282.9372) % 360;
    const highest = 2451545 + mean + 0.0053 * sin(m) - 0.0069 * sin(2 * l);
    const tilt = Math.asin(sin(l) * sin(23.4397)) / rad;
    const c = (sin(-0.833) - sin(latitude) * sin(tilt)) / (cos(latitude) * cos(tilt));
    if (c > 1)
        return { night: true };
    if (c < -1)
        return { day: true };
    const half = Math.acos(c) / rad / 360;
    const ms = j => Math.round((j - 2440587.5) * 864e5);
    return { rise: ms(highest - half), set: ms(highest + half) };
}

/** "+5230+01322" from the list of time zones as [52.5, 13.37] */
function place(iso) {
    const m = iso.match(/^([+-])(\d{2})(\d{2})(\d{2})?([+-])(\d{3})(\d{2})(\d{2})?$/);
    if (!m)
        return null;
    const degrees = (sign, d, min, s) => (sign === "-" ? -1 : 1) * (parseInt(d) + parseInt(min) / 60 + (s ? parseInt(s) / 3600 : 0));
    return [degrees(m[1], m[2], m[3], m[4]), degrees(m[5], m[6], m[7], m[8])];
}

/** The moon: { share: how much of it shines, name }. Counted from a new moon in the year 2000, right to half a day. */
function moon(at) {
    const age = ((at - 947182440000) / 864e5 / 29.530588853 % 1 + 1) % 1;       // 0 = new, 0.5 = full
    const share = (1 - Math.cos(age * 2 * Math.PI)) / 2;
    return { share, name: share < 0.02 ? "New moon" : share > 0.98 ? "Full moon" : `${age < 0.5 ? "Waxing" : "Waning"} moon, ${Math.round(share * 100)}%` };
}

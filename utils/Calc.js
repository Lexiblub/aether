// The launcher's calculator: arithmetic, percentages, units, currencies, number
// systems and dates. Reads the text itself; nothing is ever run as code.
.pragma library

// name: [kind, how many of the kind's base unit]. The first name of a unit is shown.
const UNITS = {
    length: { base: "m", units: {
        mm: 0.001, cm: 0.01, dm: 0.1, m: 1, km: 1000, "µm um micron microns": 1e-6, nm: 1e-9,
        "in inch inches \"": 0.0254, "ft foot feet": 0.3048, "yd yard yards": 0.9144,
        "mi mile miles": 1609.344, "nmi": 1852, "ly lightyear lightyears": 9.4607304725808e15, "au": 149597870700
    } },
    mass: { base: "kg", units: {
        mg: 1e-6, "g gram grams": 0.001, "kg kilo kilos kilogram kilograms": 1, "t ton tons tonne tonnes": 1000,
        "lb lbs pound pounds": 0.45359237, "oz ounce ounces": 0.028349523125, "st stone": 6.35029318
    } },
    time: { base: "s", units: {
        ns: 1e-9, "µs us": 1e-6, ms: 0.001, "s sec secs second seconds": 1, "min mins minute minutes": 60,
        "h hr hrs hour hours": 3600, "d day days": 86400, "wk week weeks": 604800,
        "month months": 2629746, "y yr year years": 31556952
    } },
    data: { base: "B", units: {
        "bit bits": 0.125, "B byte bytes": 1, "kB KB kb": 1e3, "MB mb": 1e6, "GB gb": 1e9, "TB tb": 1e12, "PB pb": 1e15,
        "KiB kib": 1024, "MiB mib": 1048576, "GiB gib": 1073741824, "TiB tib": 1099511627776,
        "kbit kbits": 125, "Mbit mbit mbits": 125e3, "Gbit gbit gbits": 125e6
    } },
    speed: { base: "m/s", units: {
        "m/s mps": 1, "km/h kmh kph": 1 / 3.6, "mph mi/h": 0.44704, "kn knot knots kt": 1852 / 3600, "ft/s fps": 0.3048
    } },
    area: { base: "m²", units: {
        "mm² mm2": 1e-6, "cm² cm2": 1e-4, "m² m2 sqm": 1, "km² km2": 1e6, "ha hectare hectares": 1e4, "acre acres": 4046.8564224,
        "ft² ft2 sqft": 0.09290304, "in² in2 sqin": 0.00064516, "mi² mi2 sqmi": 2589988.110336
    } },
    volume: { base: "l", units: {
        "ml milliliter milliliters": 0.001, "cl": 0.01, "dl": 0.1, "l liter liters litre litres": 1, "m³ m3": 1000, "cm³ cm3": 0.001,
        "gal gallon gallons": 3.785411784, "qt quart quarts": 0.946352946, "pt pint pints": 0.473176473, "cup cups": 0.2365882365,
        "floz": 0.0295735295625, "tbsp tablespoon tablespoons": 0.01478676478125, "tsp teaspoon teaspoons": 0.00492892159375
    } },
    energy: { base: "J", units: {
        "J joule joules": 1, kJ: 1e3, MJ: 1e6, "cal": 4.184, "kcal": 4184, "Wh wh": 3600, "kWh kwh": 3.6e6, "eV ev": 1.602176634e-19, "BTU btu": 1055.05585262
    } },
    power: { base: "W", units: { mW: 0.001, "W watt watts": 1, "kW kw": 1e3, "MW": 1e6, "hp horsepower": 745.6998715823, "PS ps": 735.49875 } },
    pressure: { base: "Pa", units: { "Pa pa": 1, "hPa hpa mbar": 100, "kPa kpa": 1e3, "bar": 1e5, "psi": 6894.757293168, "atm": 101325, "mmHg mmhg": 133.322387415 } },
    angle: { base: "°", units: { "° deg degree degrees": 1, "rad radian radians": 180 / Math.PI, "turn turns": 360 } },
    frequency: { base: "Hz", units: { "Hz hz": 1, "kHz khz": 1e3, "MHz mhz": 1e6, "GHz ghz": 1e9 } }
};
const TEMPERATURES = { "°C": "c °c celsius", "°F": "f °f fahrenheit", K: "k kelvin" };

const byName = {};
for (const kind in UNITS) {
    for (const names in UNITS[kind].units) {
        const all = names.split(" ");
        for (const n of all)
            byName[n] = { kind, name: all[0], factor: UNITS[kind].units[names] };
    }
}

function unit(name, rates) {
    if (byName[name]) return byName[name];
    const lower = name.toLowerCase();
    for (const t in TEMPERATURES) {
        if (TEMPERATURES[t].split(" ").includes(lower)) return { kind: "temperature", name: t };
    }
    const money = { "€": "EUR", "$": "USD", "£": "GBP", "¥": "JPY", euro: "EUR", euros: "EUR", dollar: "USD", dollars: "USD" }[lower] ?? name.toUpperCase();
    if (rates && rates[money]) return { kind: "money", name: money, factor: 1 / rates[money] };
    return byName[lower] ?? null;
}

function convert(value, from, to) {
    if (from.kind !== to.kind) return NaN;
    if (from.kind !== "temperature") return value * from.factor / to.factor;
    const c = from.name === "°F" ? (value - 32) / 1.8 : from.name === "K" ? value - 273.15 : value;
    return to.name === "°F" ? c * 1.8 + 32 : to.name === "K" ? c + 273.15 : c;
}

const FUNCTIONS = {
    sqrt: Math.sqrt, cbrt: Math.cbrt, abs: Math.abs, round: Math.round, floor: Math.floor, ceil: Math.ceil,
    ln: Math.log, log: Math.log10, log2: Math.log2, exp: Math.exp,
    sin: Math.sin, cos: Math.cos, tan: Math.tan, asin: Math.asin, acos: Math.acos, atan: Math.atan,
    min: Math.min, max: Math.max
};
const CONSTANTS = { pi: Math.PI, "π": Math.PI, e: Math.E, tau: 2 * Math.PI, phi: (1 + Math.sqrt(5)) / 2 };

function tokens(text) {
    const out = [];
    const pattern = /\s*(?:(0x[0-9a-f]+|0b[01]+|0o[0-7]+)|((?:\d+\.?\d*|\.\d+)(?:e[+-]?\d+)?)|([a-zπ][a-z0-9]*)|(\*\*|[-+*\/^%!(),×÷·√−]))/iy;
    let at = 0;
    text = text.trim();
    while (at < text.length) {
        pattern.lastIndex = at;
        const m = pattern.exec(text);
        if (!m) return null;
        at = pattern.lastIndex;
        if (m[1]) out.push({ n: Number(m[1]) });
        else if (m[2]) out.push({ n: Number(m[2]) });
        else if (m[3]) out.push({ w: m[3].toLowerCase() });
        else out.push({ o: { "×": "*", "·": "*", "÷": "/", "**": "^", "−": "-" }[m[4]] ?? m[4] });
    }
    return out;
}

// Works out an expression. Returns NaN for anything that is not one.
function arithmetic(text) {
    const list = tokens(text);
    if (!list || !list.length) return NaN;
    let at = 0;
    const next = o => list[at] && list[at].o === o && ++at;

    function sum() {
        let left = product();
        while (true) {
            const sign = next("+") ? 1 : next("-") ? -1 : 0;
            if (!sign) return left;
            const right = product();
            // 80 + 25% adds a quarter of the 80
            left = { v: left.v + sign * (right.percent ? left.v * right.v : right.v) };
        }
    }
    function product() {
        let left = power();
        while (true) {
            if (next("*")) left = { v: left.v * power().v };
            else if (next("/")) left = { v: left.v / power().v };
            else if (next("%")) left = { v: left.v % power().v };      // a percent sign with a number after it
            else if (list[at] && list[at].w === "of") { at++; left = { v: left.v * power().v }; }
            else if (list[at] && list[at].w === "mod") { at++; left = { v: left.v % power().v }; }
            else if (list[at] && (list[at].w || list[at].o === "(" || list[at].o === "√")) left = { v: left.v * power().v };   // 2pi, 3(4+1)
            else return left;
        }
    }
    function power() {
        if (next("-")) return { v: -power().v };
        if (next("+")) return power();
        let base = suffix();
        if (next("^")) base = { v: Math.pow(base.v, power().v) };
        return base;
    }
    function suffix() {
        let value = atom();
        while (true) {
            if (next("!")) {
                if (value.v < 0 || value.v > 170 || value.v % 1) return { v: NaN };
                let f = 1;
                for (let i = 2; i <= value.v; i++) f *= i;
                value = { v: f };
            } else if (list[at] && list[at].o === "%" && !(list[at + 1] && (list[at + 1].n !== undefined || list[at + 1].o === "("))) {
                at++;
                value = { v: value.v / 100, percent: true };
            } else {
                return value;
            }
        }
    }
    function atom() {
        const t = list[at++];
        if (!t) return { v: NaN };
        if (t.n !== undefined) return { v: t.n };
        if (t.o === "(") {
            const inside = sum();
            next(")") || at === list.length || (inside.v = NaN);    // a missing ) at the end is fine
            return { v: inside.v };
        }
        if (t.o === "√") return { v: Math.sqrt(suffix().v) };
        if (t.w && FUNCTIONS[t.w]) {
            if (!next("(")) return { v: FUNCTIONS[t.w](suffix().v) };
            const args = [sum().v];
            while (next(",")) args.push(sum().v);
            if (!next(")") && at < list.length) return { v: NaN };
            return { v: FUNCTIONS[t.w](...args) };
        }
        return { v: t.w in CONSTANTS ? CONSTANTS[t.w] : NaN };
    }

    const result = sum();
    return at === list.length ? result.v : NaN;
}

function format(value) {
    if (!isFinite(value)) return "";
    if (value === 0) return "0";
    const size = Math.abs(value);
    if (size >= 1e15 || size < 1e-6) return value.toExponential(6).replace(/\.?0+e/, "e").replace("e+", "e");
    return String(Number(value.toPrecision(12)));
}

// 1234567.5 -> 1 234 567.5, to read it more easily
function grouped(text) {
    return /^-?\d{5,}(\.|$)/.test(text) ? text.replace(/^(-?\d+)/, d => d.replace(/\B(?=(\d{3})+$)/g, "\u202f")) : text;
}

const MONTHS = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"];

function day(text, now) {
    const t = text.trim().toLowerCase();
    const today = new Date(now.getFullYear(), now.getMonth(), now.getDate());
    const shift = { today: 0, now: 0, tomorrow: 1, yesterday: -1 }[t];
    if (shift !== undefined) return new Date(today.getFullYear(), today.getMonth(), today.getDate() + shift);
    if (t === "christmas") return new Date(today.getFullYear(), 11, 25);
    let m = /^(\d{4})-(\d{1,2})-(\d{1,2})$/.exec(t);
    if (m) return new Date(+m[1], m[2] - 1, +m[3]);
    m = /^(\d{1,2})\.(\d{1,2})\.(\d{4})?$/.exec(t);
    if (m) return new Date(m[3] ? +m[3] : today.getFullYear(), m[2] - 1, +m[1]);
    m = /^(\d{1,2})\.? ([a-z]{3})[a-z]*\.?(?: (\d{4}))?$/.exec(t) ?? /^()([a-z]{3})[a-z]* (\d{1,2})(?:,? (\d{4}))?$/.exec(t);
    if (!m || !MONTHS.includes(m[2])) return null;
    const monthFirst = m[1] === "";
    const year = monthFirst ? m[4] : m[3];
    return new Date(year ? +year : today.getFullYear(), MONTHS.indexOf(m[2]), +(monthFirst ? m[3] : m[1]));
}

function dates(text, now) {
    const days = (a, b) => Math.round((Date.UTC(b.getFullYear(), b.getMonth(), b.getDate()) - Date.UTC(a.getFullYear(), a.getMonth(), a.getDate())) / 864e5);
    const plural = n => `${n} ${Math.abs(n) === 1 ? "day" : "days"}`;
    let m = /^(?:days?|how long|how many days) (until|till|to|since) (.+)$/i.exec(text);
    if (m) {
        const other = day(m[2], now);
        if (!other) return null;
        const since = m[1].toLowerCase() === "since";
        if (!since && !/\d{4}/.test(m[2]) && days(now, other) < 0) other.setFullYear(other.getFullYear() + 1);
        const n = since ? days(other, now) : days(now, other);
        return { text: plural(n), value: String(n), date: other };
    }
    m = /^(.+?)\s*([-+])\s*(\d+)\s*(days?|d|weeks?|w|months?|years?|y)$/i.exec(text) ?? /^()in (\d+) (days?|weeks?|months?|years?)$/i.exec(text);
    if (m) {
        const from = m[1] === "" ? day("today", now) : day(m[1], now);
        if (!from) return null;
        const [sign, count, what] = m[1] === "" ? [1, +m[2], m[3]] : [m[2] === "-" ? -1 : 1, +m[3], m[4]];
        const n = sign * count;
        const c = what[0].toLowerCase();
        const to = c === "m" ? new Date(from.getFullYear(), from.getMonth() + n, from.getDate())
            : c === "y" ? new Date(from.getFullYear() + n, from.getMonth(), from.getDate())
            : new Date(from.getFullYear(), from.getMonth(), from.getDate() + n * (c === "w" ? 7 : 1));
        return { date: to };
    }
    m = /^(.+?)\s+(?:-|to|until)\s+(.+)$/i.exec(text);
    if (m) {
        const [a, b] = [day(m[1], now), day(m[2], now)];
        if (a && b) return { text: plural(Math.abs(days(a, b))), value: String(Math.abs(days(a, b))) };
    }
    return null;
}

/**
 * The answer to what someone typed: { text, value, how }, or null if it is no sum.
 *   text   to show, value   to copy, how   what was understood
 *   date   instead of the two, if the answer is a day
 *   needs  "money" if it takes exchange rates, which there are none of
 */
function answer(input, rates, now) {
    let text = input.trim().replace(/^=\s*/, "").replace(/\s+/g, " ");
    if (!text) return null;

    const when = dates(text, now ?? new Date());
    if (when) return Object.assign({ how: text }, when);

    // 3,5 is a number too, except between the brackets of min() and max()
    if (!/\b(min|max)\s*\(/i.test(text)) text = text.replace(/(\d),(\d)/g, "$1.$2");

    const base = /^(.+?) (?:in|to|as) (hex|hexadecimal|bin|binary|oct|octal|dec|decimal)$/i.exec(text);
    if (base) {
        const v = arithmetic(base[1]);
        if (!Number.isSafeInteger(v)) return null;
        const [radix, prefix] = { h: [16, "0x"], b: [2, "0b"], o: [8, "0o"], d: [10, ""] }[base[2][0].toLowerCase()];
        const shown = (v < 0 ? "-" : "") + prefix + Math.abs(v).toString(radix);
        return { text: shown, value: shown, how: base[1] };
    }

    const wanted = /^([€$£¥])?\s*(.*?\d[\d.)]*)\s*([a-z°µ€$£¥"][a-z0-9°µ²³\/]*)?\s+(?:in|to|as|into|=|->)\s+([a-z°µ€$£¥][a-z0-9°µ²³\/]*)$/i.exec(text);
    if (wanted) {
        const names = [wanted[1] || wanted[3], wanted[4]];
        if (!names[0]) return null;
        const v = arithmetic(wanted[2]);
        const [from, to] = names.map(n => unit(n, rates));
        if (from && to) {
            const result = convert(v, from, to);
            if (isNaN(result)) return null;
            const shown = to.kind === "money" ? result.toFixed(2) : format(Number(result.toPrecision(7)));
            return { text: `${grouped(shown)} ${to.name}`, value: shown, how: `${format(v)} ${from.name}` };
        }
        if (!rates && !isNaN(v) && names.every(n => /^([a-z]{3}|[€$£¥]|euros?|dollars?)$/i.test(n))) return { needs: "money", how: text };
        return null;
    }

    // A plain number or word is no sum
    if (!/[-+*\/^%!(×÷·√−]|\bof\b|\bmod\b|^0[xbo]/i.test(text) && !/^[\d. ]*(pi|π|tau|phi)$/i.test(text)) return null;
    if (/^[-+]?[\d.]+$/.test(text)) return null;
    const v = arithmetic(text);
    return isNaN(v) || !isFinite(v) ? null : { text: grouped(format(v)), value: format(v), how: text };
}

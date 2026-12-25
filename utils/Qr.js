.pragma library

// QR codes: encode(text) gives rows of true (dark) and false. Bytes, error correction M.
// Follows ISO/IEC 18004.

// How many error correction bytes each block has, and how many blocks, for versions 1 to 40
const CHECK = [10, 16, 26, 18, 24, 16, 18, 22, 22, 26, 30, 22, 22, 24, 24, 28, 28, 26, 26, 26, 26, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28];
const BLOCKS = [1, 1, 1, 2, 2, 4, 4, 4, 5, 5, 5, 8, 9, 9, 10, 10, 11, 13, 14, 16, 17, 17, 18, 20, 21, 23, 25, 26, 28, 29, 31, 33, 35, 37, 38, 40, 43, 45, 47, 49];

/** Room for data and error correction together, in bytes. */
function room(version) {
    let bits = (16 * version + 128) * version + 64;
    if (version >= 2) {
        const n = Math.floor(version / 7) + 2;
        bits -= (25 * n - 10) * n - 55;
        if (version >= 7)
            bits -= 36;
    }
    return Math.floor(bits / 8);
}

function utf8(text) {
    return unescape(encodeURIComponent(text)).split("").map(c => c.charCodeAt(0));
}

// ----- error correction: polynomials over the field with 256 elements -----

function times(a, b) {
    let out = 0;
    for (let i = 7; i >= 0; i--)
        out = (out << 1) ^ ((out >>> 7) * 0x11d) ^ (((b >>> i) & 1) * a);
    return out;
}

function divisor(degree) {
    const out = new Array(degree).fill(0);
    out[degree - 1] = 1;
    let root = 1;
    for (let i = 0; i < degree; i++) {
        for (let j = 0; j < degree; j++)
            out[j] = times(out[j], root) ^ (out[j + 1] || 0);
        root = times(root, 2);
    }
    return out;
}

function remainder(data, by) {
    const out = new Array(by.length).fill(0);
    for (const b of data) {
        const factor = b ^ out.shift();
        out.push(0);
        for (let i = 0; i < by.length; i++)
            out[i] ^= times(by[i], factor);
    }
    return out;
}

// ----- the code -----

function encode(text) {
    const data = utf8(text);
    let version = 1;
    const dataRoom = v => room(v) - CHECK[v - 1] * BLOCKS[v - 1];
    while (version <= 40 && data.length * 8 + 4 + (version < 10 ? 8 : 16) > dataRoom(version) * 8)
        version++;
    if (version > 40)
        return null;

    // Kind, length, bytes, end, filled up
    const bits = [];
    const put = (value, count) => { for (let i = count - 1; i >= 0; i--) bits.push((value >>> i) & 1); };
    put(4, 4);
    put(data.length, version < 10 ? 8 : 16);
    for (const b of data)
        put(b, 8);
    const total = dataRoom(version) * 8;
    put(0, Math.min(4, total - bits.length));
    put(0, (8 - bits.length % 8) % 8);
    for (let pad = 0xec; bits.length < total; pad ^= 0xec ^ 0x11)
        put(pad, 8);
    const bytes = [];
    for (let i = 0; i < bits.length; i += 8)
        bytes.push(bits.slice(i, i + 8).reduce((a, b) => a << 1 | b, 0));

    // Blocks with their error correction, then mixed
    const count = BLOCKS[version - 1], check = CHECK[version - 1], all = room(version);
    const short = Math.floor(all / count), shortOnes = count - all % count;
    const by = divisor(check), blocks = [];
    for (let i = 0, at = 0; i < count; i++) {
        const part = bytes.slice(at, at += short - check + (i < shortOnes ? 0 : 1));
        const ending = remainder(part, by);
        if (i < shortOnes)
            part.push(-1);
        blocks.push(part.concat(ending));
    }
    const mixed = [];
    for (let i = 0; i < blocks[0].length; i++)
        for (const block of blocks)
            if (block[i] >= 0)
                mixed.push(block[i]);

    // The fixed patterns
    const size = version * 4 + 17;
    const dark = [], fixed = [];
    for (let y = 0; y < size; y++) {
        dark.push(new Array(size).fill(false));
        fixed.push(new Array(size).fill(false));
    }
    const set = (x, y, on) => {
        if (x >= 0 && y >= 0 && x < size && y < size) {
            dark[y][x] = on;
            fixed[y][x] = true;
        }
    };
    for (let i = 0; i < size; i++) {
        set(6, i, i % 2 === 0);
        set(i, 6, i % 2 === 0);
    }
    for (const [cx, cy] of [[3, 3], [size - 4, 3], [3, size - 4]])
        for (let dy = -4; dy <= 4; dy++)
            for (let dx = -4; dx <= 4; dx++) {
                const far = Math.max(Math.abs(dx), Math.abs(dy));
                set(cx + dx, cy + dy, far !== 2 && far !== 4);
            }
    const places = [];
    if (version > 1) {
        const n = Math.floor(version / 7) + 2;
        const step = version === 32 ? 26 : Math.ceil((version * 4 + 4) / (n * 2 - 2)) * 2;
        for (let at = size - 7; places.length < n - 1; at -= step)
            places.unshift(at);
        places.unshift(6);
    }
    const last = places.length - 1;
    for (let i = 0; i <= last; i++)
        for (let j = 0; j <= last; j++)
            if (!(i === 0 && j === 0 || i === 0 && j === last || i === last && j === 0))
                for (let dy = -2; dy <= 2; dy++)
                    for (let dx = -2; dx <= 2; dx++)
                        set(places[i] + dx, places[j] + dy, Math.max(Math.abs(dx), Math.abs(dy)) !== 1);

    const format = mask => {
        let rest = mask;            // level M is 0
        for (let i = 0; i < 10; i++)
            rest = (rest << 1) ^ ((rest >>> 9) * 0x537);
        const code = (mask << 10 | rest) ^ 0x5412, bit = i => (code >>> i & 1) === 1;
        for (let i = 0; i <= 5; i++)
            set(8, i, bit(i));
        set(8, 7, bit(6));
        set(8, 8, bit(7));
        set(7, 8, bit(8));
        for (let i = 9; i < 15; i++)
            set(14 - i, 8, bit(i));
        for (let i = 0; i < 8; i++)
            set(size - 1 - i, 8, bit(i));
        for (let i = 8; i < 15; i++)
            set(8, size - 15 + i, bit(i));
        set(8, size - 8, true);
    };
    format(0);
    if (version >= 7) {
        let rest = version;
        for (let i = 0; i < 12; i++)
            rest = (rest << 1) ^ ((rest >>> 11) * 0x1f25);
        const code = version << 12 | rest;
        for (let i = 0; i < 18; i++) {
            const on = (code >>> i & 1) === 1, a = size - 11 + i % 3, b = Math.floor(i / 3);
            set(a, b, on);
            set(b, a, on);
        }
    }

    // The data in its zigzag
    let i = 0;
    for (let right = size - 1; right >= 1; right -= 2) {
        if (right === 6)
            right = 5;
        for (let step = 0; step < size; step++)
            for (let j = 0; j < 2; j++) {
                const x = right - j, y = ((right + 1) & 2) === 0 ? size - 1 - step : step;
                if (!fixed[y][x] && i < mixed.length * 8) {
                    dark[y][x] = (mixed[i >>> 3] >>> (7 - (i & 7)) & 1) === 1;
                    i++;
                }
            }
    }

    // The mask that is easiest to read
    const masks = [(x, y) => (x + y) % 2, (x, y) => y % 2, x => x % 3, (x, y) => (x + y) % 3, (x, y) => (Math.floor(x / 3) + Math.floor(y / 2)) % 2,
        (x, y) => x * y % 2 + x * y % 3, (x, y) => (x * y % 2 + x * y % 3) % 2, (x, y) => ((x + y) % 2 + x * y % 3) % 2];
    const apply = mask => {
        for (let y = 0; y < size; y++)
            for (let x = 0; x < size; x++)
                if (!fixed[y][x] && masks[mask](x, y) === 0)
                    dark[y][x] = !dark[y][x];
    };
    let best = 0, least = Infinity;
    for (let mask = 0; mask < 8; mask++) {
        apply(mask);
        format(mask);
        const bad = penalty(dark, size);
        if (bad < least) {
            least = bad;
            best = mask;
        }
        apply(mask);
    }
    apply(best);
    format(best);
    return dark;
}

/** Long runs, squares and things that look like the corners make a code hard to read. */
function penalty(dark, size) {
    let bad = 0, count = 0;
    for (const turned of [false, true])
        for (let a = 0; a < size; a++) {
            let run = 0, before = null, line = "";
            for (let b = 0; b < size; b++) {
                const on = turned ? dark[b][a] : dark[a][b];
                line += on ? "1" : "0";
                if (on === before) {
                    run++;
                    bad += run === 5 ? 3 : run > 5 ? 1 : 0;
                } else {
                    before = on;
                    run = 1;
                }
            }
            for (const look of ["10111010000", "00001011101"])
                for (let at = line.indexOf(look); at >= 0; at = line.indexOf(look, at + 1))
                    bad += 40;
        }
    for (let y = 0; y < size; y++)
        for (let x = 0; x < size; x++) {
            count += dark[y][x] ? 1 : 0;
            if (x < size - 1 && y < size - 1 && dark[y][x] === dark[y][x + 1] && dark[y][x] === dark[y + 1][x] && dark[y][x] === dark[y + 1][x + 1])
                bad += 3;
        }
    return bad + Math.floor(Math.abs(count * 20 - size * size * 10) / (size * size)) * 10;
}

// ----- Wi-Fi networks in a code, as phones make and read them -----

function wifiText(ssid, password, kind) {
    const safe = text => text.replace(/([\\;,:"])/g, "\\$1");
    return `WIFI:T:${password ? kind || "WPA" : "nopass"};S:${safe(ssid)};${password ? `P:${safe(password)};` : ""};`;
}

/** { ssid, password } or null. */
function wifiFrom(text) {
    if (!/^WIFI:/i.test(text))
        return null;
    const out = { ssid: "", password: "" };
    const parts = text.slice(5).match(/(?:\\.|[^;\\])+/g) || [];
    for (const part of parts) {
        const value = part.slice(2).replace(/\\(.)/g, "$1");
        if (/^S:/i.test(part))
            out.ssid = value;
        else if (/^P:/i.test(part))
            out.password = value;
    }
    return out.ssid ? out : null;
}

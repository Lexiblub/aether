// Lightweight fzf-style fuzzy matcher.
// score(): higher is better, -1 means no match.
.pragma library

function score(needle, haystack) {
    if (!needle)
        return 0;
    const n = needle.toLowerCase();
    const h = haystack.toLowerCase();

    // Exact / prefix / substring fast paths
    if (h === n) return 1000;
    if (h.startsWith(n)) return 900 - h.length;
    const sub = h.indexOf(n);
    if (sub >= 0) return 700 - sub - h.length * 0.1;

    // Subsequence walk with adjacency + word-boundary bonuses
    let s = 0, hi = 0, prev = -2;
    for (let ni = 0; ni < n.length; ni++) {
        const ch = n[ni];
        let found = -1;
        while (hi < h.length) {
            if (h[hi] === ch) { found = hi; break; }
            hi++;
        }
        if (found < 0)
            return -1;
        s += 10;
        if (found === prev + 1) s += 15;                       // consecutive
        if (found === 0 || " -_./".includes(h[found - 1])) s += 20; // word start
        prev = found;
        hi = found + 1;
    }
    return s - h.length * 0.5;
}

// The items that match, best first, each with its score: [{ item, score }].
// keysOf(item) lists the texts to look in. The first one counts most.
function rank(needle, items, keysOf) {
    const found = [];
    for (const item of items) {
        let best = -1, less = 0;
        for (const k of keysOf(item)) {
            const sc = k ? score(needle, k) - less : -1;
            if (sc > best) best = sc;
            less = 100;
        }
        if (best >= 0)
            found.push({ item, score: best });
    }
    return found.sort((a, b) => b.score - a.score);
}

function filter(needle, items, keysOf, limit) {
    return needle ? rank(needle, items, keysOf).slice(0, limit).map(e => e.item) : items.slice(0, limit);
}

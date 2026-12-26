// Lightweight fzf-style fuzzy matcher.
.pragma library

// Higher is better, -1 means no match. With words, the start of a word is a better place than
// the middle of one. That is right for names, and too much for sentences.
function score(needle, haystack, words) {
    if (!needle)
        return 0;
    const n = needle.toLowerCase();
    const h = haystack.toLowerCase();

    // Exact / prefix / substring fast paths
    if (h === n) return 1000;
    if (h.startsWith(n)) return 900 - h.length;
    const sub = h.indexOf(n);
    for (let at = sub; words && at > 0; at = h.indexOf(n, at + 1))
        if (" -_./(".includes(h[at - 1])) return 800 - at - h.length * 0.1;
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
// keysOf(item) lists the texts to look in: its name, which counts most, then other words for
// it, then sentences. The first two are words, or as many as you say.
function rank(needle, items, keysOf, words) {
    const found = [];
    for (const item of items) {
        const keys = keysOf(item);
        let best = -1;
        for (let i = 0; i < keys.length; i++) {
            const sc = keys[i] ? score(needle, keys[i], i < (words || 2)) - (i ? 100 : 0) : -1;
            if (sc > best) best = sc;
        }
        if (best >= 0)
            found.push({ item, score: best, at: found.length });
    }
    return found.sort((a, b) => b.score - a.score || a.at - b.at);
}

function filter(needle, items, keysOf, limit) {
    return needle ? rank(needle, items, keysOf).slice(0, limit).map(e => e.item) : items.slice(0, limit);
}

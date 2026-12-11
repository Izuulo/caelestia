.pragma library

// Izuulo/caelestia: the >wallpaper strip's search rules (WallMeta.query).
// Colour names and "fav" are filters, every other word has to match the name, the key, the kind or a tag.
// Colour buckets are yomichi's: 0-11 = hues from red in 30° steps (red orange yellow lime green teal cyan blue indigo purple magenta pink), 12 = grey.
// A colour word covers the buckets a person would call that colour.

const COLOURS = {
    red: [0],
    orange: [1],
    yellow: [2],
    lime: [3],
    green: [3, 4, 5],
    teal: [5, 6],
    cyan: [6],
    blue: [6, 7, 8],
    indigo: [8],
    purple: [9, 10],
    violet: [9],
    magenta: [10],
    pink: [10, 11],
    grey: [12],
    gray: [12]
};

const FAVOURITE = ["fav", "favourite", "favorite"];

// "red anime fav" -> { words: ["anime"], buckets: [0], fav: true }; buckets is null when no colour word was typed
function parse(search) {
    const words = [];
    let buckets = null;
    let fav = false;
    for (const w of String(search ?? "").toLowerCase().split(/\s+/)) {
        if (!w)
            continue;
        if (Object.prototype.hasOwnProperty.call(COLOURS, w))
            buckets = (buckets ?? []).concat(COLOURS[w]);
        else if (FAVOURITE.includes(w))
            fav = true;
        else
            words.push(w);
    }
    return { words, buckets, fav };
}

// entry: a WallMeta strip entry; parsed: parse()'s result; tab: "all" | "static" | "animated" | "recent" (every kind, see recent())
function matches(entry, parsed, tab) {
    if (tab === "static" && entry.type !== "static")
        return false;
    if (tab === "animated" && entry.type !== "video" && entry.type !== "we")
        return false;
    if (parsed.fav && !entry.favourite)
        return false;
    if (parsed.buckets && !parsed.buckets.includes(entry.bucket))
        return false;
    const kind = entry.type === "we" ? "engine scene wallpaper engine animated" : entry.type === "video" ? "video animated" : "";
    const hay = (entry.relativePath + " " + entry.key + " " + kind + " " + entry.tags.join(" ")).toLowerCase();
    return parsed.words.every(w => hay.includes(w));
}

// The Recent tab: only what came in lately. Newest first by the file's time (skwd's mtime, seconds), nothing older than
// `since` (seconds), at most `limit`; entries without a time (not known to skwd) are left out. Does not change the array it is given.
function recent(entries, limit, since) {
    return entries.filter(e => e.mtime > 0 && e.mtime >= since).sort((a, b) => b.mtime - a.mtime).slice(0, limit);
}

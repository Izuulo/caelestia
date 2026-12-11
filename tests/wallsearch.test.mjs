import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import vm from "node:vm";

// wallsearch.js is a QML `.pragma library`: drop that line and run it in a plain context
const here = dirname(fileURLToPath(import.meta.url));
const src = readFileSync(join(here, "../shell/utils/scripts/wallsearch.js"), "utf8").replace(/^\.pragma.*$/m, "");
const ctx = vm.createContext({});
vm.runInContext(`${src}\nthis.parse = parse; this.matches = matches; this.recent = recent;`, ctx);
const plain = x => JSON.parse(JSON.stringify(x)); // objects from another realm fail deepEqual's prototype check
const parse = s => plain(ctx.parse(s));
const matches = (e, s, tab = "all") => ctx.matches(e, ctx.parse(s), tab);

const entry = (o = {}) => ({ type: "static", tags: [], bucket: -1, favourite: false, relativePath: "", key: "", ...o });

test("empty search has no words and no filters", () => {
    assert.deepEqual(parse(""), { words: [], buckets: null, fav: false });
    assert.deepEqual(parse("   "), { words: [], buckets: null, fav: false });
});

test("colour words become bucket filters and are not text", () => {
    assert.deepEqual(parse("red frieren"), { words: ["frieren"], buckets: [0], fav: false });
    assert.deepEqual(parse("Blue").buckets, [6, 7, 8]);
    assert.deepEqual(parse("grey").buckets, [12]);
    assert.deepEqual(parse("gray").buckets, [12]);
});

test("several colour words add up", () => {
    assert.deepEqual(parse("red orange").buckets, [0, 1]);
});

test("fav, favourite and favorite are the favourites filter", () => {
    for (const w of ["fav", "favourite", "favorite", "FAV"])
        assert.deepEqual(parse(w), { words: [], buckets: null, fav: true });
});

test("words that are names of Object.prototype members stay plain text", () => {
    assert.deepEqual(parse("constructor toString"), { words: ["constructor", "tostring"], buckets: null, fav: false });
});

test("colour filter keeps only entries in those buckets", () => {
    assert.equal(matches(entry({ bucket: 0 }), "red"), true);
    assert.equal(matches(entry({ bucket: 5 }), "red"), false);
    assert.equal(matches(entry({ bucket: -1 }), "red"), false);
});

test("fav keeps only favourites", () => {
    assert.equal(matches(entry({ favourite: true }), "fav"), true);
    assert.equal(matches(entry({ favourite: false }), "fav"), false);
});

test("words match name, key and tags, all of them", () => {
    const e = entry({ relativePath: "Frieren sky", key: "frieren.png", tags: ["anime", "night"] });
    assert.equal(matches(e, "frieren"), true);
    assert.equal(matches(e, "anime night"), true);
    assert.equal(matches(e, "anime day"), false);
});

test("colour and text combine", () => {
    const e = entry({ tags: ["anime"], bucket: 8 });
    assert.equal(matches(e, "blue anime"), true);
    assert.equal(matches(e, "red anime"), false);
});

test("tabs: static / animated", () => {
    const still = entry({ type: "static" });
    const video = entry({ type: "video" });
    const scene = entry({ type: "we" });
    assert.deepEqual([still, video, scene].map(e => matches(e, "", "static")), [true, false, false]);
    assert.deepEqual([still, video, scene].map(e => matches(e, "", "animated")), [false, true, true]);
    assert.deepEqual([still, video, scene].map(e => matches(e, "", "all")), [true, true, true]);
});

test("kind words still work", () => {
    assert.equal(matches(entry({ type: "video" }), "video"), true);
    assert.equal(matches(entry({ type: "we" }), "scene"), true);
    assert.equal(matches(entry({ type: "we" }), "engine"), true);
    assert.equal(matches(entry({ type: "video" }), "animated"), true);
    assert.equal(matches(entry({ type: "static" }), "video"), false);
});

test("recent: newest first, capped, nothing older than the cutoff, entries without a time left out", () => {
    const es = [entry({ key: "a", mtime: 10 }), entry({ key: "b", mtime: 30 }), entry({ key: "c" }), entry({ key: "d", mtime: 20 })];
    assert.deepEqual(plain(ctx.recent(es, 10, 0)).map(e => e.key), ["b", "d", "a"]);
    assert.deepEqual(plain(ctx.recent(es, 2, 0)).map(e => e.key), ["b", "d"]);
    assert.deepEqual(plain(ctx.recent(es, 10, 20)).map(e => e.key), ["b", "d"]); // a is older than the cutoff
    assert.deepEqual(plain(ctx.recent(es, 10, 31)), []);
    assert.deepEqual(es.map(e => e.key), ["a", "b", "c", "d"]); // the input keeps its order
});

test("the recent tab matches every kind", () => {
    assert.equal(matches(entry({ type: "we" }), "", "recent"), true);
    assert.equal(matches(entry({ type: "static" }), "", "recent"), true);
});

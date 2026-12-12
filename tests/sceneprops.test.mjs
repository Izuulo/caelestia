import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import vm from "node:vm";

// sceneprops.js is a QML `.pragma library`: drop that line and run it in a plain context
const here = dirname(fileURLToPath(import.meta.url));
const src = readFileSync(join(here, "../shell/utils/scripts/sceneprops.js"), "utf8").replace(/^\.pragma.*$/m, "");
const ctx = vm.createContext({});
vm.runInContext(`${src}\nthis.S = { label, rows, parseColour, formatColour, slider, toSave };`, ctx);
const S = ctx.S;
const plain = x => JSON.parse(JSON.stringify(x)); // objects from another realm fail deepEqual's prototype check

test("labels: plain text, HTML stripped, Wallpaper Engine's own keys named, name as fallback", () => {
    assert.equal(S.label({ name: "clock", text: "Clock" }), "Clock");
    assert.equal(S.label({ name: "m", text: "<br />色彩模式<br />Color Mode<br />" }), "色彩模式 Color Mode");
    assert.equal(S.label({ name: "schemecolor", text: "ui_browse_properties_scheme_color" }), "Scheme colour");
    assert.equal(S.label({ name: "x", text: "ui_browse_properties_some_thing" }), "Some thing");
    assert.equal(S.label({ name: "showDate", text: "" }), "showDate");
    assert.equal(S.label({ name: "a", text: "Tom &amp; Jerry&nbsp;" }), "Tom & Jerry");
    assert.equal(S.label({ name: "b", text: "&thinsp;&emsp;Background &amp; Light" }), "Background & Light");
    assert.equal(S.label({ name: "c", text: "&#9733; Stars &#x2728;" }), "\u2605 Stars \u2728");
    assert.equal(S.label({ name: "d", text: "&emsp;&emsp;" }), "d");
});

test("colours: Wallpaper Engine's 'r g b' in 0..1, or 0..255, round trip", () => {
    assert.deepEqual(plain(S.parseColour("1 0.5 0")), [1, 0.5, 0]);
    assert.deepEqual(plain(S.parseColour("255 0 51")), [1, 0, 0.2]);
    assert.deepEqual(plain(S.parseColour("garbage")), [0, 0, 0]);
    assert.equal(S.formatColour([1, 0.5, 0.33333333]), "1 0.5 0.3333");
});

test("sliders: whole steps unless the property is fractional", () => {
    assert.deepEqual(plain(S.slider({ min: 0, max: 2000, value: 250 })), { min: 0, max: 2000, step: 1, decimals: 0 });
    assert.deepEqual(plain(S.slider({ min: 0, max: 1, fraction: true, precision: 2 })), { min: 0, max: 1, step: 0.01, decimals: 2 });
    assert.deepEqual(plain(S.slider({ min: 0, max: 1, fraction: true })), { min: 0, max: 1, step: 0.01, decimals: 2 });
    assert.deepEqual(plain(S.slider({ min: 5, max: 5 })), { min: 5, max: 6, step: 1, decimals: 0 }); // never an empty range
});

const props = [
    { name: "schemecolor", order: 0, text: "ui_browse_properties_scheme_color", type: "color", value: "0 0 0" },
    { name: "clock", order: 100, text: "Clock", type: "bool", value: true },
    { name: "showDate", order: 101, text: "Date", type: "bool", value: false },
    { name: "dateFmt", order: 102, text: "Date format", type: "combo", value: 1, condition: "showDate.value == true",
      options: [{ label: "Long", value: 1 }, { label: "Short", value: 2, condition: "clock.value == true" }] },
    { name: "speed", order: 103, text: "Speed", type: "slider", value: 250, min: 0, max: 2000 },
    { name: "note", order: 104, text: "<b>About</b>", type: "text" },
    { name: "pic", order: 105, text: "Picture", type: "file" },
    { name: "broken", order: 106, text: "Broken", type: "bool", value: true, condition: "nope.value ==== 1" },
    { name: "name", order: 107, text: "Name", type: "textinput", value: "hi" },
    { name: "", order: 108, text: "", type: "" }
];

test("rows: saved values win over defaults, unsupported kinds left out, conditions hide rows", () => {
    const rows = plain(S.rows(props, {}));
    assert.deepEqual(rows.map(r => r.name), ["schemecolor", "clock", "showDate", "speed", "note", "broken", "name"]);
    assert.equal(rows.find(r => r.name === "clock").value, true);
    assert.equal(rows.find(r => r.name === "schemecolor").label, "Scheme colour");
    assert.equal(rows.find(r => r.name === "note").type, "text");

    const on = plain(S.rows(props, { showDate: true, clock: false, speed: 900 }));
    assert.ok(on.some(r => r.name === "dateFmt"));
    assert.equal(on.find(r => r.name === "clock").value, false);
    assert.equal(on.find(r => r.name === "speed").value, 900);
    // the "Short" option needs the clock on
    assert.deepEqual(on.find(r => r.name === "dateFmt").options.map(o => o.label), ["Long"]);
    const both = plain(S.rows(props, { showDate: true }));
    assert.deepEqual(both.find(r => r.name === "dateFmt").options.map(o => o.label), ["Long", "Short"]);
});

test("rows: conditions compare loosely (combo values may be strings)", () => {
    const p = [
        { name: "mode", type: "combo", value: "2", options: [{ label: "a", value: "1" }, { label: "b", value: "2" }] },
        { name: "extra", type: "bool", value: true, condition: "mode.value == 2" }
    ];
    assert.ok(plain(S.rows(p, {})).some(r => r.name === "extra"));
    assert.ok(!plain(S.rows(p, { mode: "1" })).some(r => r.name === "extra"));
});

test("toSave: only what differs from the scene's defaults is kept", () => {
    assert.deepEqual(plain(S.toSave(props, { clock: true, showDate: true, speed: 250, gone: 3 })), { showDate: true });
    assert.deepEqual(plain(S.toSave(props, { schemecolor: "0 0 0", name: "hello" })), { name: "hello" });
});

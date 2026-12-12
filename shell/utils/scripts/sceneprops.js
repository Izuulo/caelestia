.pragma library

// Izuulo/caelestia: a Wallpaper Engine scene's own settings (its project.json "general.properties", as skwd-daemon's
// `wall we_properties` gives them) for the strip's Scene panel (modules/launcher/ScenePanel.qml).
// skwd-daemon keeps the values you set per scene and passes them to linux-wallpaperengine as --set-property.

const KINDS = ["bool", "slider", "combo", "color", "textinput", "text", "group"];
// Wallpaper Engine's own translation keys that show up as labels
const KEYS = {
    ui_browse_properties_scheme_color: "Scheme colour"
};

const ENTITIES = { amp: "&", lt: "<", gt: ">", quot: "\"", apos: "'" };

function _clean(s) {
    return ("" + (s ?? ""))
        .replace(/<[^>]*>/g, " ")
        .replace(/&#(x[0-9a-f]+|[0-9]+);/gi, (m, n) => {
            const code = n[0] === "x" || n[0] === "X" ? parseInt(n.slice(1), 16) : parseInt(n, 10);
            return code > 0 && code <= 0x10ffff ? String.fromCodePoint(code) : " ";
        })
        // named entities: the few that are characters, every other (nbsp, emsp, thinsp, …) spacing
        .replace(/&([a-z]+);/gi, (m, name) => ENTITIES[name.toLowerCase()] ?? " ")
        .replace(/\s+/g, " ")
        .trim();
}

function label(prop) {
    const t = _clean(prop.text);
    if (KEYS[t])
        return KEYS[t];
    if (/^ui_[a-z0-9_]+$/.test(t)) {
        const words = t.replace(/^ui_(browse_)?(properties_)?/, "").replace(/_/g, " ");
        return words.charAt(0).toUpperCase() + words.slice(1);
    }
    return t || prop.name || "";
}

// "r g b" in 0..1 (Wallpaper Engine's form); some scenes write 0..255
function parseColour(v) {
    const parts = ("" + (v ?? "")).trim().split(/[\s,]+/).map(Number);
    if (parts.length < 3 || parts.slice(0, 3).some(n => !isFinite(n)))
        return [0, 0, 0];
    const rgb = parts.slice(0, 3);
    const scale = rgb.some(n => n > 1) ? 255 : 1;
    return rgb.map(n => Math.max(0, Math.min(1, n / scale)));
}

function formatColour(rgb) {
    return rgb.map(n => +(+n).toFixed(4)).join(" ");
}

function slider(prop) {
    const min = isFinite(+prop.min) ? +prop.min : 0;
    let max = isFinite(+prop.max) ? +prop.max : 100;
    if (max <= min)
        max = min + 1;
    if (!prop.fraction)
        return { min, max, step: 1, decimals: 0 };
    const decimals = isFinite(+prop.precision) && +prop.precision > 0 ? Math.min(+prop.precision, 4) : 2;
    return { min, max, step: Math.pow(10, -decimals), decimals };
}

function _value(prop, values) {
    return values && Object.prototype.hasOwnProperty.call(values, prop.name) ? values[prop.name] : prop.value;
}

// Evaluates a condition like "showDate.value == true && mode.value != 2" against the current values. One that can't
// be read (a typo in the scene, an unknown name) shows the row, as Wallpaper Engine itself would rather than hide it.
function _holds(condition, props, values) {
    if (!condition || !("" + condition).trim())
        return true;
    const names = props.map(p => p.name).filter(n => /^[A-Za-z_$][\w$]*$/.test(n));
    try {
        const f = new Function(...names, `"use strict"; return (${condition});`);
        return !!f(...names.map(n => ({ value: _value(props.find(p => p.name === n), values) })));
    } catch (e) {
        return true;
    }
}

// The rows to draw, in the scene's order: {name, type, label, value, options (combo), slider (slider)}.
// Pictures, folders, scene textures and shortcuts are left out (linux-wallpaperengine can't take them).
function rows(properties, values) {
    const props = (properties || []).filter(p => p && p.name && KINDS.includes(("" + (p.type || "")).toLowerCase()));
    const sorted = props.slice().sort((a, b) => (a.order ?? 1e9) - (b.order ?? 1e9));
    const out = [];
    for (const p of sorted) {
        if (!_holds(p.condition, props, values))
            continue;
        const type = ("" + p.type).toLowerCase();
        const row = { name: p.name, type, label: label(p), value: _value(p, values) };
        if (type === "combo")
            row.options = (p.options || []).filter(o => _holds(o.condition, props, values)).map(o => ({ label: _clean(o.label) || ("" + o.value), value: o.value }));
        if (type === "slider")
            row.slider = slider(p);
        out.push(row);
    }
    return out;
}

function _same(type, a, b) {
    if (type === "color")
        return formatColour(parseColour(a)) === formatColour(parseColour(b));
    if (type === "bool")
        return !!a === !!b;
    return a == b; // combo values come as numbers or strings
}

// What to hand skwd-daemon (`wall set_we_props`): only the values that differ from the scene's own defaults,
// so a scene update's new defaults still come through for everything you left alone.
function toSave(properties, values) {
    const out = {};
    for (const p of properties || []) {
        if (!p || !p.name || !values || !Object.prototype.hasOwnProperty.call(values, p.name))
            continue;
        const type = ("" + (p.type || "")).toLowerCase();
        if (!_same(type, values[p.name], p.value))
            out[p.name] = values[p.name];
    }
    return out;
}

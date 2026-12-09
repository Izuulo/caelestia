pragma Singleton

// Izuulo/caelestia: yomichi's wallpaper data for the >wallpaper strip (rice piece 3, step 1).
// Reads skwd-daemon (`skwd wall list`: type, tags, colour bucket, favourite, thumbnails) and filters by
// tab (all / static / video / we / wallhaven / workshop / fav), colour bucket (0-11 hues, 12 = grey) and search words (names + tags).
// Without skwd-daemon `available` stays false and the strip shows Caelestia's own list, unfiltered.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Singleton {
    id: root

    property bool available: false
    property var meta: ({}) // file name / Workshop id -> skwd entry
    property var extras: [] // videos and Wallpaper Engine scenes (not in Caelestia's file list)

    property string tab: "all"
    property int colour: -1
    property string remote: "" // the download window is open on this source: "wallhaven" | "workshop" (DownloadBrowser sets it)

    // Strip entries: plain objects with path (what CachingImage shows), relativePath (label), file (picture to
    // apply), type, tags, favourite, key (skwd name).
    readonly property var entries: {
        const out = [];
        for (const w of Wallpapers.list) {
            const fileName = w.path.slice(w.path.lastIndexOf("/") + 1); // skwd keys pictures by file name
            const m = meta[fileName] ?? null;
            out.push({
                path: w.path,
                file: w.path,
                relativePath: w.relativePath,
                key: fileName,
                type: "static",
                tags: m ? m.tags : [],
                bucket: m ? m.bucket : -1,
                favourite: m ? m.favourite : false,
                uses: m ? m.uses : 0
            });
        }
        return out.concat(extras);
    }

    function bucketOf(hue: int): int {
        return hue === 99 ? 12 : hue;
    }

    // The Wallhaven tab: wallhaven.cc results (Wallhaven.qml runs the search; the colour dot goes along).
    // Only the results shape the model: download state is read per thumbnail, so a download doesn't rebuild the strip.
    readonly property var wallhavenEntries: Wallhaven.results.map(r => ({
                path: r.thumb,
                full: r.full,
                relativePath: [r.resolution, r.category].filter(x => x).join(" · "),
                key: r.id,
                type: "wallhaven",
                tags: [],
                bucket: -1,
                favourite: false,
                uses: 0
            }))

    // The Workshop tab: Steam Workshop results (Workshop.qml searches; skwd-daemon downloads).
    readonly property var workshopEntries: Workshop.results.map(r => ({
                path: r.preview,
                relativePath: [r.title, r.kind, r.favourites ? Workshop.count(r.favourites) + " ♥" : ""].filter(x => x).join(" · "),
                key: r.id,
                size: r.size,
                type: "workshop",
                tags: r.tags,
                bucket: -1,
                favourite: false,
                uses: 0
            }))

    // a Workshop item to apply once skwd-daemon lists it (it adds new items from its folder watcher)
    property string applyWhenListed: ""
    property int listTries: 0

    Binding {
        target: Workshop
        property: "wanted"
        value: root.tab === "workshop" || root.remote === "workshop"
    }

    Binding {
        target: Wallhaven
        property: "wanted"
        value: root.tab === "wallhaven" || root.remote === "wallhaven"
    }

    Binding {
        target: Wallhaven
        property: "colour"
        value: root.colour
    }

    function query(search: string): var {
        if (tab === "wallhaven")
            return wallhavenEntries;
        if (tab === "workshop")
            return workshopEntries;
        const words = search.toLowerCase().split(/\s+/).filter(w => w);
        return entries.filter(e => {
            if (tab === "fav" ? !e.favourite : tab !== "all" && e.type !== tab)
                return false;
            if (colour >= 0 && e.bucket !== colour)
                return false;
            const kind = e.type === "we" ? "engine scene wallpaper engine" : e.type === "video" ? "video" : "";
            const hay = (e.relativePath + " " + e.key + " " + kind + " " + e.tags.join(" ")).toLowerCase();
            return words.every(w => hay.includes(w));
        });
    }

    // Pictures and videos go to Caelestia through yomichi's wallfx: its outline transition plays on its own layer
    // while Caelestia switches underneath (`wallfx apply`, WALLFX_TARGET=caelestia). A video plays on its first
    // frame, which becomes Caelestia's picture (colours), then skwd-daemon plays the video under the shell
    // (Wallpapers.video). An Engine scene does the same on its Workshop preview (wallfx finds it; the thumbnail is
    // the fallback still). Without wallfx: a plain set, or for a video / scene skwd's apply with the colours as they are.
    function apply(entry: var): void {
        if (entry.type === "wallhaven") {
            Wallhaven.download(entry.key, entry.full, true); // applied when it's here (onDownloaded)
            return;
        }
        if (entry.type === "workshop") {
            Workshop.download(entry.key, true); // applied once skwd lists it (onDownloaded)
            return;
        }
        const we = entry.type === "we";
        if (we ? !entry.weId : entry.type !== "static" && entry.type !== "video" || !entry.file)
            return;
        fxProc.file = we ? entry.path : entry.file;
        fxProc.weId = we ? entry.weId : "";
        fxProc.video = entry.type !== "static";
        fxProc.running = false;
        fxProc.running = true;
    }

    // shift ↵ in the Wallhaven / Workshop tab: download (into skwd), not applied
    function download(entry: var): void {
        if (entry.type === "wallhaven")
            Wallhaven.download(entry.key, entry.full, false);
        else if (entry.type === "workshop")
            Workshop.download(entry.key, false);
    }

    function applyListed(): void {
        if (!applyWhenListed)
            return;
        const e = extras.find(x => x.weId === applyWhenListed);
        if (e) {
            applyWhenListed = "";
            apply(e);
        } else if (listTries++ < 30) {
            listRetry.restart(); // skwd is still reading the new item (thumbnail, type)
        } else {
            applyWhenListed = "";
        }
    }

    // A Wallhaven / Workshop entry: "local" (it's in the folder), "downloading" (queued too), "error", or "" (not here yet).
    // Reads the services' maps, so a binding that calls this updates as downloads progress.
    function remoteState(entry: var): string {
        const k = entry.key;
        if (entry.type === "workshop") {
            const s = Workshop.status[k] ?? "";
            return Workshop.local[k] || s === "done" ? "local" : s === "queued" || s === "downloading" ? "downloading" : s === "error" || s === "auth_error" ? "error" : "";
        }
        return Wallhaven.local[k] ? "local" : Wallhaven.status[k] ?? "";
    }

    function remoteProgress(entry: var): real {
        return (entry.type === "workshop" ? Workshop.progress : Wallhaven.progress)[entry.key] ?? 0;
    }

    function toggleFavourite(entry: var): void {
        const fav = !entry.favourite;
        favProc.command = ["skwd", "wall", "set_favourite", JSON.stringify({
                name: entry.key,
                favourite: fav
            })];
        favProc.running = true;
        if (meta[entry.key])
            meta[entry.key].favourite = fav;
        extras = extras.map(e => e.key === entry.key ? Object.assign({}, e, {
                favourite: fav
            }) : e);
        metaChanged();
    }

    function refresh(): void {
        listProc.running = true;
    }

    Component.onCompleted: refresh()

    Connections {
        function onDownloaded(id: string, file: string, andApply: bool): void {
            root.refresh();
            if (andApply)
                root.apply({
                    type: "static",
                    file
                });
        }

        target: Wallhaven
    }

    Connections {
        function onDownloaded(id: string, andApply: bool): void {
            if (andApply) {
                root.applyWhenListed = id;
                root.listTries = 0;
            }
            root.refresh();
        }

        target: Workshop
    }

    Timer {
        id: listRetry

        interval: 1000
        onTriggered: root.refresh()
    }

    Process {
        id: listProc

        command: ["skwd", "wall", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                let data;
                try {
                    data = JSON.parse(text);
                } catch (e) {
                    root.available = false;
                    Wallpapers.previewPicture = true;
                    return;
                }
                const meta = {};
                const extras = [];
                for (const w of data.wallpapers ?? []) {
                    // skwd gives tags as an array or as a JSON string, depending on who wrote them
                    let tags = w.tags ?? [];
                    if (typeof tags === "string")
                        try {
                            tags = JSON.parse(tags || "[]");
                        } catch (e) {
                            tags = [];
                        }
                    if (!Array.isArray(tags))
                        tags = [];
                    const m = {
                        tags,
                        bucket: root.bucketOf(w.hue ?? 99),
                        favourite: !!w.favourite,
                        uses: w.apply_count ?? 0
                    };
                    meta[w.name] = m;
                    if (w.type === "video" || w.type === "we")
                        extras.push({
                            path: w.thumb || w.thumb_sm,
                            file: w.video_file || "",
                            relativePath: w.name, // the title (the badge says video / scene); searched like the tags
                            key: w.name,
                            weId: w.we_id || "",
                            type: w.type,
                            tags,
                            bucket: m.bucket,
                            favourite: m.favourite,
                            uses: m.uses
                        });
                }
                root.meta = meta;
                root.extras = extras;
                root.available = true;
                Wallpapers.previewPicture = false; // the outline plays from the picture on screen
                root.applyListed();
            }
        }
        onExited: code => {
            if (code !== 0) {
                root.available = false;
                Wallpapers.previewPicture = true;
            }
        }
    }

    Process {
        id: favProc
    }

    // wallfx: $WALLFX, else yomichi's copy (this repo sits in yomichi/external/caelestia), else ~/yomichi's, else PATH.
    // 127 = no wallfx anywhere.
    Process {
        id: fxProc

        property string file
        property string weId
        property bool video

        command: ["sh", "-c", `for f in "$WALLFX" "$(realpath "$1" 2>/dev/null)/../../../shell/wallpicker/wallfx/wallfx" \
"$HOME/yomichi/shell/wallpicker/wallfx/wallfx" "$(command -v wallfx)"; do
  [ -n "$f" ] && [ -x "$f" ] && WALLFX_TARGET=caelestia exec "$f" apply --extra "$3" "$2"
done
exit 127`, "sh", Quickshell.shellDir, file, JSON.stringify(weId ? {
                _we: weId
            } : {})]
        onExited: code => {
            if (code === 0)
                return;
            if (!video) {
                Wallpapers.setWallpaper(file);
                return;
            }
            if (code !== 127) // wallfx ran and did its own plain change
                return;
            Quickshell.execDetached(["skwd", "wall", "apply", JSON.stringify(weId ? {
                    type: "we",
                    we_id: weId,
                    screens: Quickshell.screens.map(s => s.name) // a scene renders only on the screens given
                } : {
                    type: "video",
                    path: file
                })]);
            Wallpapers.videoOn("", weId ? {
                type: "we",
                we_id: weId
            } : {
                type: "video",
                path: file
            });
        }
    }
}

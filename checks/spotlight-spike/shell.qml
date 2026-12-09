// Spike: run Spotlight's real apps + calc providers inside upstream Quickshell (what Caelestia uses).
import QtQuick
import Quickshell

ShellRoot {
    id: root
    readonly property string dir: Quickshell.env("YOMICHI_SPOTLIGHT")
    readonly property string term: Quickshell.env("SPIKE_TERM") || "kitty"
    property var provs: ({})

    QtObject {
        id: api
        readonly property string home: Quickshell.env("HOME")
        function usageBoost(key) { return 0 }
        function bumpUsage(key) {}
        function copy(text) {}
        function icon(name) { return name ? Quickshell.iconPath(name, true) : "" }
    }

    Component.onCompleted: {
        for (const id of ["apps", "calc"]) {
            const c = Qt.createComponent("file://" + root.dir + "/plugins/" + id + "/Provider.qml")
            if (c.status !== Component.Ready) { console.log("SPIKE " + id + " LOADFAIL " + c.errorString()); continue }
            const p = c.createObject(root, { pluginId: id, manifest: {}, api: api })
            if (!p) { console.log("SPIKE " + id + " CREATEFAIL"); continue }
            const t = id === "calc" ? "2+2*3" : root.term
            p.term = t
            p.prefixed = false
            p.search(t, false)
            provs[id] = p
        }
        done.start()
    }
    Timer {
        id: done
        interval: 2500
        onTriggered: {
            for (const id in root.provs) console.log("SPIKE " + id + " " + JSON.stringify(root.provs[id].results.map(r => r.title)))
            Qt.quit()
        }
    }
}

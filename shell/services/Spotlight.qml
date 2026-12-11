pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Hosts Spotlight's engine (spotlight/core/Engine.qml in this repo) for the launcher drawer. The folder comes from
// $TSUKIYO_SPOTLIGHT (hypr-user.lua sets it); without it nothing loads and the launcher is Caelestia's own.
Singleton {
    id: root

    readonly property string dir: Quickshell.env("TSUKIYO_SPOTLIGHT") || Quickshell.env("YOMICHI_SPOTLIGHT")
    property var engine: null
    readonly property bool ready: engine !== null && engine.manifests.length > 0
    readonly property var items: ready ? engine.view.items : []
    readonly property int selected: engine ? engine.selected : 0

    signal closeRequested

    // Spotlight's colour names are Material's, in snake_case: Caelestia's palette feeds them directly.
    readonly property var bridgedColors: ({
            primary: Colours.palette.m3primary,
            on_primary: Colours.palette.m3onPrimary,
            primary_container: Colours.palette.m3primaryContainer,
            secondary: Colours.palette.m3secondary,
            tertiary: Colours.palette.m3tertiary,
            surface: Colours.palette.m3surface,
            surface_container: Colours.palette.m3surfaceContainer,
            surface_container_high: Colours.palette.m3surfaceContainerHigh,
            on_surface: Colours.palette.m3onSurface,
            on_surface_variant: Colours.palette.m3onSurfaceVariant,
            outline: Colours.palette.m3outline,
            error: Colours.palette.m3error
        })

    function show(): void {
        if (engine)
            engine.show();
    }
    function hide(): void {
        if (engine)
            engine.hide();
    }
    function setText(t: string): void {
        if (engine)
            engine.text = t;
    }
    function flush(): void {
        if (engine)
            engine.flush();
    }
    function openFace(id: string): void {
        if (engine)
            engine.openFace(id);
    }
    function select(i: int): void {
        if (engine)
            engine.select(i);
    }
    function activate(item: var, mods: var): void {
        if (engine)
            engine.activate(item, mods || {});
    }

    Component.onCompleted: {
        if (!dir)
            return;
        const c = Qt.createComponent("file://" + dir + "/core/Engine.qml");
        if (c.status !== Component.Ready) {
            console.warn("spotlight host: Engine.qml:", c.errorString());
            return;
        }
        engine = c.createObject(root, {
            dir: root.dir,
            loadColors: false,
            disabledPrefixes: [">"],
            flatIcons: true,
            colors: root.bridgedColors
        });
    }

    Binding {
        target: root.engine
        property: "colors"
        value: root.bridgedColors
        when: root.engine !== null
    }

    Connections {
        function onOpenChanged(): void {
            if (!root.engine.open)
                root.closeRequested();
        }

        target: root.engine
    }

    IpcHandler {
        function setText(text: string): void {
            root.setText(text);
        }
        function show(): void {
            root.show();
        }
        function hide(): void {
            root.hide();
        }
        // Open a face (plugin id: power, settings, tankobon, lumen, …) in the open drawer; faceWith hands it an arg
        // (Lumen's question). back() closes the face, like Esc.
        function face(id: string): void {
            root.openFace(id);
        }
        function faceWith(id: string, arg: string): void {
            if (root.engine)
                root.engine.openFace(id, arg);
        }
        function back(): void {
            if (root.engine)
                root.engine.closeFace();
        }
        function dump(): string {
            if (!root.engine)
                return JSON.stringify({
                    ready: false
                });
            const v = root.engine.view;
            return JSON.stringify({
                ready: root.ready,
                face: root.engine.face,
                selected: root.engine.selected,
                hint: root.engine.prefixHint,
                rows: v.rows.map(r => r.kind === "header" ? "# " + r.title : v.items[r.index].title)
            });
        }

        target: "spotlight"
    }
}

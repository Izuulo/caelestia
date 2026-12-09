pragma ComponentBehavior: Bound

import "items"
import QtQuick
import Quickshell
import Caelestia.Config
import qs.components.controls
import qs.services

PathView {
    id: root

    required property SearchBar search
    required property var screenState
    required property var panels
    required property var content

    readonly property int itemWidth: Tokens.sizes.launcher.wallpaperWidth * 0.8 + Tokens.padding.medium * 2

    readonly property int numItems: {
        const screen = (QsWindow.window as QsWindow)?.screen;
        if (!screen)
            return 0;

        // Screen width - 4x outer rounding - 2x max side thickness (cause centered)
        const barMargins = Math.max(Config.border.thickness, panels.bar.implicitWidth);
        let outerMargins = 0;
        if (panels.popouts.hasCurrent && panels.popouts.currentCenter + panels.popouts.nonAnimHeight / 2 > screen.height - content.implicitHeight - Config.border.thickness * 2)
            outerMargins = panels.popouts.nonAnimWidth;
        if ((screenState.utilities || screenState.sidebar) && panels.utilities.implicitWidth > outerMargins)
            outerMargins = panels.utilities.implicitWidth;
        const maxWidth = screen.width - Config.border.rounding * 4 - (barMargins + outerMargins) * 2;

        if (maxWidth <= 0)
            return 0;

        const maxItemsOnScreen = Math.floor(maxWidth / itemWidth);
        const visible = Math.min(maxItemsOnScreen, Config.launcher.maxWallpapers, scriptModel.values.length);

        if (visible === 2)
            return 1;
        if (visible > 1 && visible % 2 === 0)
            return visible - 1;
        return visible;
    }

    model: ScriptModel {
        id: scriptModel

        readonly property string search: root.search.text.split(" ").slice(1).join(" ")

        values: WallMeta.available ? WallMeta.query(search) : Wallpapers.query(search)
        // Izuulo/caelestia: more Wallhaven results (page 2+) keep the place in the strip
        onValuesChanged: if (WallMeta.tab === "wallhaven" ? Wallhaven.page <= 1 : WallMeta.tab !== "workshop" || Workshop.page <= 1)
            root.currentIndex = search ? 0 : values.findIndex(w => w.path === Wallpapers.actualCurrent)
    }

    Component.onCompleted: {
        currentIndex = scriptModel.values.findIndex(w => w.path === Wallpapers.actualCurrent);
        WallMeta.refresh(); // Izuulo/caelestia: pick up what skwd-daemon has learnt since (new videos, tags, favourites)
    }
    Component.onDestruction: Wallpapers.stopPreview()

    onCurrentItemChanged: {
        if (currentItem && !(currentItem as WallpaperItem).remote)
            Wallpapers.preview((currentItem as WallpaperItem).modelData.path);
    }

    // Izuulo/caelestia: the Wallhaven / Workshop tab searches with the launcher's text and loads more near the end
    onCurrentIndexChanged: if (currentIndex >= count - 3) {
        if (WallMeta.tab === "wallhaven")
            Wallhaven.loadMore();
        else if (WallMeta.tab === "workshop")
            Workshop.loadMore();
    }

    Binding {
        target: Wallhaven
        property: "query"
        value: scriptModel.search
        when: WallMeta.tab === "wallhaven"
    }

    Binding {
        target: Workshop
        property: "query"
        value: scriptModel.search
        when: WallMeta.tab === "workshop"
    }

    implicitWidth: Math.min(numItems, count) * itemWidth
    pathItemCount: numItems
    cacheItemCount: 4

    snapMode: PathView.SnapToItem
    preferredHighlightBegin: 0.5
    preferredHighlightEnd: 0.5
    highlightRangeMode: PathView.StrictlyEnforceRange

    delegate: WallpaperItem {
        screenState: root.screenState
    }

    path: Path {
        startY: root.height / 2

        PathAttribute {
            name: "z"
            value: 0
        }
        PathLine {
            x: root.width / 2
            relativeY: 0
        }
        PathAttribute {
            name: "z"
            value: 1
        }
        PathLine {
            x: root.width
            relativeY: 0
        }
    }

    CustomMouseArea {
        function onWheel(event: WheelEvent): void {
            if (event.angleDelta.y > 0)
                root.decrementCurrentIndex();
            else if (event.angleDelta.y < 0)
                root.incrementCurrentIndex();
        }

        anchors.fill: parent
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.modules.launcher.services

Item {
    id: root

    required property ScreenState screenState
    required property var panels
    required property real maxHeight

    readonly property int padding: Tokens.padding.large
    readonly property int rounding: Tokens.rounding.extraLarge

    implicitWidth: listWrapper.width + padding * 2
    implicitHeight: search.height + listWrapper.height + padding + search.anchors.bottomMargin

    Item {
        id: listWrapper

        implicitWidth: list.width
        implicitHeight: list.height + root.padding

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: search.top
        anchors.bottomMargin: root.padding

        ContentList {
            id: list

            content: root
            screenState: root.screenState
            panels: root.panels
            maxHeight: root.maxHeight - search.implicitHeight - root.padding * 3
            search: search
            padding: root.padding
            rounding: root.rounding
        }
    }

    Connections {
        function onCloseRequested(): void {
            root.screenState.launcher = false;
        }

        target: Spotlight
    }

    SearchBar {
        id: search

        objectName: "launcherSearch"

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: root.padding
        anchors.bottomMargin: CUtils.clamp(root.padding - Config.border.thickness, 0, root.padding)

        topPadding: Math.round((Tokens.padding.medium + Tokens.padding.large) / 2)
        bottomPadding: Math.round((Tokens.padding.medium + Tokens.padding.large) / 2)

        placeholderText: Tr.tr("Type \"%1\" for commands").arg(GlobalConfig.launcher.actionPrefix)

        // The ">" commands belong to Caelestia's own lists: Spotlight's plugins don't search them
        onTextChanged: Spotlight.setText(text.startsWith(GlobalConfig.launcher.actionPrefix) ? "" : text)

        // The engine publishes results up to 150 ms after typing: settle it first, then pick from its list,
        // not from the drawer's delegates (they only update on the next frame, so currentItem can still be the old row).
        // The engine's own selection is the row: it resets to 0 for a new query and follows the item through republishes.
        function spotlightRow(): var {
            // A Down right before Enter: tell the engine about it first (no-op unless the list shows Spotlight rows)
            list.currentList?.reportMove?.();
            Spotlight.flush();
            return Spotlight.items[Spotlight.selected];
        }

        onAccepted: {
            if (!list.showWallpapers && !text.startsWith(GlobalConfig.launcher.actionPrefix) && list.currentList?.state === "spotlight") {
                const item = spotlightRow();
                if (item) {
                    Spotlight.activate(item, {});
                    if (!item.keepOpen && !item.face)
                        root.screenState.launcher = false;
                }
                return;
            }
            const currentItem = list.currentList?.currentItem;
            if (currentItem) {
                if (list.showWallpapers) {
                    if (Colours.scheme === "dynamic" && !currentItem.remote && currentItem.modelData.path !== Wallpapers.actualCurrent)
                        Wallpapers.previewColourLock = true;
                    if (currentItem.modelData.type)
                        WallMeta.apply(currentItem.modelData);
                    else
                        Wallpapers.setWallpaper(currentItem.modelData.path);
                    root.screenState.launcher = false;
                } else if (text.startsWith(GlobalConfig.launcher.actionPrefix)) {
                    if (text.startsWith(`${GlobalConfig.launcher.actionPrefix}calc `))
                        currentItem.onClicked();
                    else
                        currentItem.modelData.onClicked(list.currentList);
                } else {
                    Apps.launch(currentItem.modelData);
                    root.screenState.launcher = false;
                }
            }
        }

        Keys.onUpPressed: list.currentList?.decrementCurrentIndex()
        Keys.onDownPressed: list.currentList?.incrementCurrentIndex()

        Keys.onEscapePressed: root.screenState.launcher = false

        Keys.onPressed: event => {
            // Izuulo/caelestia: shift ↵ in the Wallhaven / Workshop tab downloads without applying; the launcher stays open
            if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && (event.modifiers & Qt.ShiftModifier) && list.showWallpapers && ["wallhaven", "workshop"].includes(WallMeta.tab)) {
                const item = list.currentList?.currentItem;
                if (item)
                    WallMeta.download(item.modelData);
                event.accepted = true;
                return;
            }
            // Spotlight's row actions (SearchBar.qml altRun, plugins/clipboard/Bar.qml): ctrl ↵ resumes Tankobon / adds a Pokémon,
            // shift Delete removes the clipboard entry. The provider re-lists itself afterwards, so the drawer stays open.
            if (!list.showWallpapers && !text.startsWith(GlobalConfig.launcher.actionPrefix) && list.currentList?.state === "spotlight") {
                const enter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;
                if (enter && (event.modifiers & Qt.ControlModifier)) {
                    const item = spotlightRow();
                    if (item) {
                        Spotlight.activate(item, {
                            ctrl: true
                        });
                        if (!item.keepOpen && !item.face)
                            root.screenState.launcher = false;
                    }
                    event.accepted = true;
                    return;
                }
                if (event.key === Qt.Key_Delete && (event.modifiers & Qt.ShiftModifier)) {
                    const item = spotlightRow();
                    const p = item?.plugin === "clipboard" ? Spotlight.engine?.api.provider("clipboard") : null;
                    if (p?.remove(item)) {
                        event.accepted = true;
                        return;
                    }
                }
            }
            if (!GlobalConfig.launcher.vimKeybinds)
                return;

            if (event.modifiers & Qt.ControlModifier) {
                if (event.key === Qt.Key_J || event.key === Qt.Key_N) {
                    list.currentList?.incrementCurrentIndex();
                    event.accepted = true;
                } else if (event.key === Qt.Key_K || event.key === Qt.Key_P) {
                    list.currentList?.decrementCurrentIndex();
                    event.accepted = true;
                }
            } else if (event.key === Qt.Key_Tab) {
                list.currentList?.incrementCurrentIndex();
                event.accepted = true;
            } else if (event.key === Qt.Key_Backtab || (event.key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier))) {
                list.currentList?.decrementCurrentIndex();
                event.accepted = true;
            }
        }

        function applyPrefill(): void {
            if (ShellState.launcherPrefill && root.screenState.launcher) {
                text = ShellState.launcherPrefill;
                ShellState.launcherPrefill = "";
            }
        }

        Component.onCompleted: {
            forceActiveFocus();
            // Content only exists while the drawer is open, so there is no launcherChanged to catch the opening
            if (root.screenState.launcher)
                Spotlight.show();
            applyPrefill();
        }

        Connections {
            function onLauncherPrefillChanged(): void {
                search.applyPrefill();
            }

            target: ShellState
        }

        Connections {
            function onLauncherChanged(): void {
                if (!root.screenState.launcher) {
                    search.text = "";
                    Spotlight.hide();
                } else {
                    Spotlight.show();
                    Spotlight.setText(search.text.startsWith(GlobalConfig.launcher.actionPrefix) ? "" : search.text);
                }
            }

            function onSessionChanged(): void {
                if (!root.screenState.session)
                    search.forceActiveFocus();
            }

            target: root.screenState
        }
    }
}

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

    readonly property bool searchShown: !list.showDownloads // the download window has its own search field

    implicitWidth: listWrapper.width + padding * 2
    implicitHeight: (searchShown ? search.height + search.anchors.bottomMargin : 0) + listWrapper.height + padding

    Item {
        id: listWrapper

        implicitWidth: list.width
        implicitHeight: list.height + root.padding

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: root.searchShown ? search.top : parent.bottom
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
        visible: root.searchShown

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: root.padding
        anchors.bottomMargin: CUtils.clamp(root.padding - Config.border.thickness, 0, root.padding)

        topPadding: Math.round((Tokens.padding.medium + Tokens.padding.large) / 2)
        bottomPadding: Math.round((Tokens.padding.medium + Tokens.padding.large) / 2)

        // While a Spotlight face is open the bar shows its title, or its barHint when the face takes text from the bar
        // (Lumen's follow-up, Tankobon's search): then Enter is the face's barSubmit and other keys go to its barKey first.
        readonly property var faceManifest: list.showFace ? Spotlight.engine.manifestOf(Spotlight.engine.face) : null
        readonly property var barFace: list.showFace && Spotlight.engine.faceItem && Spotlight.engine.faceItem.barHint !== undefined ? Spotlight.engine.faceItem : null
        readonly property string barHint: barFace ? barFace.barHint : ""

        placeholderText: faceManifest ? (barHint || faceManifest.faceTitle) : Tr.tr("Type \"%1\" for commands").arg(GlobalConfig.launcher.actionPrefix)
        readOnly: !!faceManifest && !barHint

        onBarHintChanged: if (barHint && root.screenState.launcher) Qt.callLater(() => search.forceActiveFocus())

        // The ">" commands belong to Caelestia's own lists: Spotlight's plugins don't search them.
        // Inside a face the text is the face's (barText: live search), not a Spotlight query.
        onTextChanged: {
            if (faceManifest) {
                if (barFace && typeof barFace.barText === "function")
                    barFace.barText(text);
                return;
            }
            Spotlight.setText(text.startsWith(GlobalConfig.launcher.actionPrefix) ? "" : text);
        }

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
            if (faceManifest)
                return; // Keys.onPressed gave Enter to the face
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

        // Up, Down and Esc have their own handlers (Keys.onPressed doesn't see them): a bar face sees them first
        Keys.onUpPressed: event => {
            if (!(barFace && barFace.barKey(event)))
                list.currentList?.decrementCurrentIndex();
        }
        Keys.onDownPressed: event => {
            if (!(barFace && barFace.barKey(event)))
                list.currentList?.incrementCurrentIndex();
        }

        // Esc closes an open face first (back to the list), then the drawer
        Keys.onEscapePressed: event => {
            if (barFace && barFace.barKey(event))
                return;
            if (list.showFace)
                Spotlight.engine.closeFace();
            else
                root.screenState.launcher = false;
        }

        Keys.onPressed: event => {
            // A face that takes text from the bar (SearchBar.qml in Spotlight): Enter submits, the face sees other keys first
            if (barFace) {
                const enter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;
                const ctrl = event.modifiers & Qt.ControlModifier;
                if (enter && !ctrl && barHint && text.trim()) {
                    if (!event.isAutoRepeat && barFace.barSubmit(text))
                        text = "";
                    event.accepted = true;
                    return;
                }
                // Ctrl+C with a selection copies it as usual
                const copying = ctrl && event.key === Qt.Key_C && selectedText !== "";
                if (!copying && barFace.barKey(event)) {
                    event.accepted = true;
                    return;
                }
                if (enter) {
                    event.accepted = true;
                    return;
                }
            }
            if (list.showFace)
                return;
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

        // Opening a face empties the engine's text and closing it puts back what was typed before (engine.closeFace):
        // the bar follows the engine from a face opening until the face is closed again.
        property bool followEngine: false

        Connections {
            function onFaceChanged(): void {
                if (Spotlight.engine.face !== "") {
                    search.followEngine = true;
                } else if (search.followEngine) {
                    search.text = Spotlight.engine.text;
                    Qt.callLater(() => search.followEngine = false); // closeFace sets the text after the face
                    search.forceActiveFocus();
                }
            }

            function onTextChanged(): void {
                if (search.followEngine && search.text !== Spotlight.engine.text)
                    search.text = Spotlight.engine.text;
            }

            target: Spotlight.engine
            enabled: Spotlight.engine !== null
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

pragma ComponentBehavior: Bound

// Izuulo/caelestia: the download window = the launcher drawer's "download" state (`>download `, opened from the strip's
// download button). Search + source switch + filters on top, a thumbnail grid below, Download / Download & apply for the
// picked one. Stills = Wallhaven, Animated = Steam Workshop; Wallhaven.qml / Workshop.qml do the searching and
// downloading (skwd-daemon imports what comes in). Esc goes back to the strip.

import "items"
import QtQuick
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    required property var screenState

    property string source: "wallhaven" // "wallhaven" (Stills) | "workshop" (Animated)
    readonly property bool wallhaven: source === "wallhaven"
    readonly property var entries: wallhaven ? WallMeta.wallhavenEntries : WallMeta.workshopEntries
    readonly property var picked: grid.currentIndex >= 0 && grid.currentIndex < entries.length ? entries[grid.currentIndex] : null
    readonly property string pickedState: picked ? WallMeta.remoteState(picked) : ""
    readonly property string statusText: {
        if (wallhaven) {
            if (Wallhaven.error)
                return Wallhaven.error;
            if (Wallhaven.loading && !entries.length)
                return Tr.tr("searching wallhaven.cc…");
        } else {
            if (Workshop.error)
                return Workshop.error;
            if (Workshop.loading && !entries.length)
                return Tr.tr("searching the Workshop…");
            if (Workshop.message && Workshop.message !== "Download complete")
                return Workshop.message;
        }
        return entries.length ? Tr.tr("%1 results  ·  ↵ download + apply  ·  shift ↵ download  ·  esc back").arg(entries.length) : Tr.tr("No results");
    }

    readonly property var sorts: [
        {
            id: "toplist",
            label: Tr.tr("Toplist")
        },
        {
            id: "date_added",
            label: Tr.tr("Latest")
        },
        {
            id: "relevance",
            label: Tr.tr("Relevance")
        }
    ]
    readonly property var cats: [Tr.tr("General"), Tr.tr("Anime"), Tr.tr("People")]
    readonly property var wsSorts: [
        {
            id: "trend",
            label: Tr.tr("Trending")
        },
        {
            id: "new",
            label: Tr.tr("New")
        },
        {
            id: "toprated",
            label: Tr.tr("Top rated")
        },
        {
            id: "popular",
            label: Tr.tr("Popular")
        }
    ]

    signal closeRequested

    onSourceChanged: {
        grid.currentIndex = 0;
        grid.positionViewAtBeginning();
    }

    function loadMore(): void {
        if (wallhaven)
            Wallhaven.loadMore();
        else
            Workshop.loadMore();
    }

    // ↵ = download + apply (closes the drawer, the wallpaper changes once it is here), shift ↵ = download only
    function download(andApply: bool): void {
        if (!picked)
            return;
        if (andApply) {
            WallMeta.apply(picked);
            screenState.launcher = false;
        } else {
            WallMeta.download(picked);
        }
    }

    Component.onCompleted: field.forceActiveFocus()

    // the window owns the services while it is open (the Bindings give the old values back when it closes)
    Binding {
        target: WallMeta
        property: "remote"
        value: root.source
    }

    Binding {
        target: Wallhaven
        property: "query"
        value: field.text
        when: root.wallhaven
    }

    Binding {
        target: Workshop
        property: "query"
        value: field.text
        when: !root.wallhaven
    }

    Item {
        id: header

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Tokens.padding.large
        implicitHeight: bar.implicitHeight + filters.implicitHeight + Tokens.spacing.medium
        height: implicitHeight

        Item {
            id: bar

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            implicitHeight: field.implicitHeight
            height: implicitHeight

            IconButton {
                id: closeButton

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                icon: "close"
                type: IconButton.Text
                onClicked: root.closeRequested()
            }

            Row {
                id: switcher

                anchors.right: closeButton.left
                anchors.rightMargin: Tokens.spacing.medium
                anchors.verticalCenter: parent.verticalCenter
                spacing: Tokens.spacing.small

                FilterChip {
                    on: root.wallhaven
                    label: Tr.tr("Stills")
                    icon: "image"
                    onClicked: root.source = "wallhaven"
                }

                FilterChip {
                    on: !root.wallhaven
                    label: Tr.tr("Animated")
                    icon: "animation"
                    onClicked: root.source = "workshop"
                }
            }

            SearchBar {
                id: field

                anchors.left: parent.left
                anchors.right: switcher.left
                anchors.rightMargin: Tokens.spacing.large
                anchors.verticalCenter: parent.verticalCenter
                placeholderText: root.wallhaven ? Tr.tr("Search Wallhaven…") : Tr.tr("Search the Steam Workshop…")

                // arrows move in the grid; left / right only at the text's ends so the caret still moves
                Keys.onUpPressed: grid.moveCurrentIndexUp()
                Keys.onDownPressed: grid.moveCurrentIndexDown()
                Keys.onLeftPressed: event => {
                    if (cursorPosition === 0)
                        grid.moveCurrentIndexLeft();
                    else
                        event.accepted = false;
                }
                Keys.onRightPressed: event => {
                    if (cursorPosition === length)
                        grid.moveCurrentIndexRight();
                    else
                        event.accepted = false;
                }
                Keys.onEscapePressed: root.closeRequested()
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        if (!event.isAutoRepeat)
                            root.download(!(event.modifiers & Qt.ShiftModifier));
                        event.accepted = true;
                    }
                }
            }
        }

        // sort + category / kind chips, and Wallhaven's colour dots
        Row {
            id: filters

            anchors.top: bar.bottom
            anchors.topMargin: Tokens.spacing.medium
            anchors.left: parent.left
            spacing: Tokens.spacing.small

            Repeater {
                model: root.wallhaven ? root.sorts : root.wsSorts

                FilterChip {
                    required property var modelData

                    on: (root.wallhaven ? Wallhaven.sorting : Workshop.sorting) === modelData.id
                    label: modelData.label
                    onClicked: {
                        if (root.wallhaven)
                            Wallhaven.sorting = modelData.id;
                        else
                            Workshop.sorting = modelData.id;
                    }
                }
            }

            Item {
                implicitWidth: Tokens.spacing.medium
                implicitHeight: 1
            }

            // Wallhaven: General / Anime / People, never all three off
            Repeater {
                model: root.wallhaven ? root.cats : []

                FilterChip {
                    required property string modelData
                    required property int index

                    on: Wallhaven.categories[index] === "1"
                    label: modelData
                    onClicked: {
                        const c = Wallhaven.categories.split("");
                        c[index] = c[index] === "1" ? "0" : "1";
                        if (c.includes("1"))
                            Wallhaven.categories = c.join("");
                    }
                }
            }

            // Workshop: Scenes / Videos, one of them stays on
            FilterChip {
                visible: !root.wallhaven
                on: Workshop.scenes
                label: Tr.tr("Scenes")
                onClicked: if (Workshop.videos || !on)
                    Workshop.scenes = !on
            }

            FilterChip {
                visible: !root.wallhaven
                on: Workshop.videos
                label: Tr.tr("Videos")
                onClicked: if (Workshop.scenes || !on)
                    Workshop.videos = !on
            }

            Item {
                visible: root.wallhaven
                implicitWidth: Tokens.spacing.medium
                implicitHeight: 1
            }

            Repeater {
                model: root.wallhaven ? 13 : 0

                Item {
                    id: dot

                    required property int index
                    readonly property bool on: WallMeta.colour === index

                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: Tokens.padding.large + Tokens.padding.small
                    implicitHeight: implicitWidth

                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width - 4
                        height: width
                        radius: width / 2
                        color: "transparent"
                        border.width: dot.on ? 2 : 0
                        border.color: Colours.palette.m3onSurface
                    }

                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width - 9
                        height: width
                        radius: width / 2
                        // same buckets as yomichi's picker: 12 hues from red, then grey
                        color: dot.index === 12 ? Qt.hsla(0, 0, 0.55, 1) : Qt.hsla(dot.index / 12, 0.65, 0.55, 1)
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: WallMeta.colour = dot.on ? -1 : dot.index
                    }
                }
            }
        }
    }

    GridView {
        id: grid

        readonly property int columns: Math.max(2, Math.floor(width / (Tokens.sizes.launcher.wallpaperWidth * 0.75)))

        anchors.top: header.bottom
        anchors.topMargin: Tokens.spacing.medium
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: footer.top
        anchors.leftMargin: Tokens.padding.large
        anchors.rightMargin: Tokens.padding.large
        clip: true
        model: ScriptModel {
            values: root.entries
        }
        cellWidth: Math.floor(width / columns)
        cellHeight: Math.round(cellWidth * 9 / 16) + Tokens.padding.large * 3
        keyNavigationEnabled: false
        boundsBehavior: Flickable.StopAtBounds

        // a new search empties the results first: back to the first one
        onCountChanged: if (count === 0)
            currentIndex = 0
        onCurrentIndexChanged: {
            positionViewAtIndex(currentIndex, GridView.Contain);
            if (currentIndex >= count - columns * 2)
                root.loadMore();
        }
        onAtYEndChanged: if (atYEnd && count > 0)
            root.loadMore()

        delegate: DownloadItem {
            required property int index

            width: grid.cellWidth
            height: grid.cellHeight
            current: GridView.isCurrentItem
            onClicked: grid.currentIndex = index
        }

        StyledScrollBar.vertical: StyledScrollBar {
            flickable: grid
        }
    }

    Item {
        id: footer

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Tokens.padding.large
        implicitHeight: buttons.implicitHeight
        height: implicitHeight

        StyledText {
            anchors.left: parent.left
            anchors.right: buttons.left
            anchors.rightMargin: Tokens.spacing.large
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            text: root.statusText
            font: Tokens.font.label.small
            color: (root.wallhaven ? Wallhaven.error : Workshop.error) ? Colours.palette.m3error : Colours.palette.m3outline
        }

        Row {
            id: buttons

            anchors.right: parent.right
            spacing: Tokens.spacing.small

            TextButton {
                text: Tr.tr("Download")
                type: TextButton.Tonal
                disabled: !root.picked || root.pickedState === "local" || root.pickedState === "downloading"
                onClicked: root.download(false)
            }

            TextButton {
                text: Tr.tr("Download & apply")
                type: TextButton.Filled
                disabled: !root.picked
                onClicked: root.download(true)
            }
        }
    }
}

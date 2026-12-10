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
import qs.components.effects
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
    // Wallhaven advanced filters (the second row): purity bits are sfw / sketchy / nsfw
    property bool advanced: false
    readonly property var ratingNames: [Tr.tr("Everyone"), Tr.tr("Questionable"), Tr.tr("Mature")]
    readonly property var periods: [
        {
            d: 1,
            label: Tr.tr("1d")
        },
        {
            d: 7,
            label: Tr.tr("1w")
        },
        {
            d: 30,
            label: Tr.tr("1M")
        },
        {
            d: 90,
            label: Tr.tr("3M")
        },
        {
            d: 365,
            label: Tr.tr("1y")
        }
    ]
    readonly property var purities: [Tr.tr("SFW"), Tr.tr("Sketchy"), Tr.tr("NSFW")]
    readonly property var atleasts: [
        {
            v: "",
            label: Tr.tr("Any")
        },
        {
            v: "1920x1080",
            label: "1080p"
        },
        {
            v: "2560x1440",
            label: "1440p"
        },
        {
            v: "3840x2160",
            label: "4K"
        }
    ]
    readonly property var ratioList: [
        {
            v: "",
            label: Tr.tr("Any")
        },
        {
            v: "16x9",
            label: "16:9"
        },
        {
            v: "16x10",
            label: "16:10"
        },
        {
            v: "21x9",
            label: "21:9"
        },
        {
            v: "32x9",
            label: "32:9"
        },
        {
            v: "4x3",
            label: "4:3"
        }
    ]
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

    // Izuulo/caelestia: a Wallhaven picture smaller than one of the monitors asks before it downloads.
    // null = no question open, else { apply: bool, text: string }.
    property var lowRes: null

    // native pixels, not logical: a scaled 4K monitor still wants a 4K picture
    function shortMonitors(entry): list<string> {
        const m = /(\d+)\s*[x×]\s*(\d+)/i.exec(entry?.resolution ?? "");
        if (!m)
            return [];
        const w = parseInt(m[1]), h = parseInt(m[2]);
        return Quickshell.screens.map(s => ({
                    name: s.name,
                    w: Math.round(s.width * s.devicePixelRatio),
                    h: Math.round(s.height * s.devicePixelRatio)
                })).filter(o => w < o.w || h < o.h).map(o => `${o.name} (${o.w}×${o.h})`);
    }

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

    // ↵ = download + apply (the wallpaper changes once it is here), shift ↵ = download only
    function download(andApply: bool): void {
        if (!picked || lowRes)
            return;
        if (wallhaven && pickedState !== "local") {
            const short = shortMonitors(picked);
            if (short.length) {
                lowRes = {
                    apply: andApply,
                    text: Tr.tr("This one is %1, smaller than %2. It will look soft or stretched there.").arg(picked.resolution.replace(/x/i, "×")).arg(short.join(Tr.tr(" and ")))
                };
                return;
            }
        }
        startDownload(andApply);
    }

    function startDownload(andApply: bool): void {
        if (andApply) {
            WallMeta.apply(picked); // the window stays open: the thumbnail shows the progress, the wallpaper changes once it is here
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
        implicitHeight: bar.implicitHeight + filters.implicitHeight + Tokens.spacing.medium + (adv.visible ? adv.implicitHeight + Tokens.spacing.medium : advWs.visible ? advWs.implicitHeight + Tokens.spacing.medium : 0)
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
                    label: Tr.tr("Steam")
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
                Keys.onEscapePressed: {
                    if (root.lowRes)
                        root.lowRes = null;
                    else
                        root.closeRequested();
                }
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        if (!event.isAutoRepeat)
                            root.download(!(event.modifiers & Qt.ShiftModifier));
                        event.accepted = true;
                    }
                }
            }
        }

        // sort + category / kind chips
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

            Item {
                implicitWidth: Tokens.spacing.medium
                implicitHeight: 1
            }

            FilterChip {
                on: root.advanced
                label: Tr.tr("Advanced")
                icon: "tune"
                onClicked: root.advanced = !root.advanced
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
        }

        // advanced Wallhaven filters: purity (nsfw needs the API key), minimum resolution, ratio
        Row {
            id: adv

            visible: root.wallhaven && root.advanced
            anchors.top: filters.bottom
            anchors.topMargin: Tokens.spacing.medium
            anchors.left: parent.left
            spacing: Tokens.spacing.small

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: Tr.tr("Show")
                font: Tokens.font.label.small
                color: Colours.palette.m3outline
            }

            Repeater {
                model: root.purities

                FilterChip {
                    required property string modelData
                    required property int index

                    on: Wallhaven.purity[index] === "1"
                    label: modelData
                    onClicked: {
                        const c = Wallhaven.purity.split("");
                        c[index] = c[index] === "1" ? "0" : "1";
                        if (c.includes("1"))
                            Wallhaven.purity = c.join("");
                    }
                }
            }

            Item {
                implicitWidth: Tokens.spacing.medium
                implicitHeight: 1
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: Tr.tr("At least")
                font: Tokens.font.label.small
                color: Colours.palette.m3outline
            }

            Repeater {
                model: root.atleasts

                FilterChip {
                    required property var modelData

                    on: Wallhaven.atleast === modelData.v
                    label: modelData.label
                    onClicked: Wallhaven.atleast = modelData.v
                }
            }

            Item {
                implicitWidth: Tokens.spacing.medium
                implicitHeight: 1
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: Tr.tr("Ratio")
                font: Tokens.font.label.small
                color: Colours.palette.m3outline
            }

            Repeater {
                model: root.ratioList

                FilterChip {
                    required property var modelData

                    on: Wallhaven.ratios === modelData.v
                    label: modelData.label
                    onClicked: Wallhaven.ratios = modelData.v
                }
            }
        }

        // advanced Workshop filters: age rating, and how far back "Trending" looks
        Row {
            id: advWs

            visible: !root.wallhaven && root.advanced
            anchors.top: filters.bottom
            anchors.topMargin: Tokens.spacing.medium
            anchors.left: parent.left
            spacing: Tokens.spacing.small

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: Tr.tr("Show")
                font: Tokens.font.label.small
                color: Colours.palette.m3outline
            }

            Repeater {
                model: root.ratingNames

                FilterChip {
                    required property string modelData
                    required property int index

                    on: Workshop.ratings[index] === "1"
                    label: modelData
                    onClicked: {
                        const c = Workshop.ratings.split("");
                        c[index] = c[index] === "1" ? "0" : "1";
                        if (c.includes("1"))
                            Workshop.ratings = c.join("");
                    }
                }
            }

            Item {
                visible: Workshop.sorting === "trend"
                implicitWidth: Tokens.spacing.medium
                implicitHeight: 1
            }

            StyledText {
                visible: Workshop.sorting === "trend"
                anchors.verticalCenter: parent.verticalCenter
                text: Tr.tr("Trending over")
                font: Tokens.font.label.small
                color: Colours.palette.m3outline
            }

            Repeater {
                model: Workshop.sorting === "trend" ? root.periods : []

                FilterChip {
                    required property var modelData

                    on: Workshop.days === modelData.d
                    label: modelData.label
                    onClicked: Workshop.days = modelData.d
                }
            }
        }
    }

    GridView {
        id: grid

        readonly property real fadeAmount: 0.12
        readonly property int columns: Math.max(2, Math.floor(width / (Tokens.sizes.launcher.wallpaperWidth * 0.75)))

        anchors.top: header.bottom
        anchors.topMargin: Tokens.spacing.medium
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: footer.top
        anchors.leftMargin: Tokens.padding.large
        anchors.rightMargin: Tokens.padding.large
        clip: true

        // the bottom of the list fades out instead of ending in a hard line above the buttons
        layer.enabled: true
        layer.effect: Mask {
            maskSource: fadeMask

            Rectangle {
                id: fadeMask

                layer.enabled: true
                visible: false
                implicitWidth: grid.width
                implicitHeight: grid.height

                gradient: Gradient {
                    orientation: Gradient.Vertical

                    GradientStop {
                        color: Qt.alpha("black", 1)
                        position: 1 - grid.fadeAmount
                    }
                    GradientStop {
                        color: Qt.alpha("black", 0)
                        position: 1
                    }
                }
            }
        }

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
        // a tall window can show a whole page without scrolling: keep loading until it is full (or there is no more)
        onContentHeightChanged: if (count > 0 && contentHeight <= height)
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
    // the low-resolution question: dims the window, Esc or a click outside goes back
    Item {
        anchors.fill: parent
        z: 10
        opacity: root.lowRes ? 1 : 0
        visible: opacity > 0.01

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Qt.alpha("black", 0.5)
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onClicked: root.lowRes = null
            onWheel: wheel => wheel.accepted = true
        }

        StyledRect {
            anchors.centerIn: parent
            implicitWidth: Math.min(parent.width - Tokens.padding.large * 2, 440)
            implicitHeight: question.implicitHeight + Tokens.padding.large * 2
            radius: Tokens.rounding.large
            color: Colours.palette.m3surfaceContainerHigh

            MouseArea {
                anchors.fill: parent // a click on the card isn't a click outside it
            }

            Column {
                id: question

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.medium

                Row {
                    spacing: Tokens.spacing.small

                    MaterialIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "flag"
                        fill: 1
                        color: Colours.palette.m3tertiary
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Tr.tr("Lower resolution than your monitor")
                        font: Tokens.font.title.small
                    }
                }

                StyledText {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: root.lowRes?.text ?? ""
                    color: Colours.palette.m3onSurfaceVariant
                    font: Tokens.font.body.medium
                }

                Row {
                    anchors.right: parent.right
                    spacing: Tokens.spacing.small

                    TextButton {
                        text: Tr.tr("Go back")
                        type: TextButton.Tonal
                        onClicked: root.lowRes = null
                    }

                    TextButton {
                        text: Tr.tr("Download anyway")
                        type: TextButton.Filled
                        onClicked: {
                            const apply = root.lowRes.apply;
                            root.lowRes = null;
                            root.startDownload(apply);
                        }
                    }
                }
            }
        }
    }
}

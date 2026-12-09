pragma ComponentBehavior: Bound

// Izuulo/caelestia: the filter row above the >wallpaper strip (rice piece 3, layout A).
// Tabs (All / Pictures / Videos / Engine / Wallhaven / favourites), yomichi's colour buckets, and a count with key hints.
// In the Wallhaven tab: sort (Toplist / Latest / Relevance) and category (General / Anime / People) chips.
// In the Workshop tab: sort (Trending / New / Top rated / Popular) and kind (Scenes / Videos) chips instead of colours.

import QtQuick
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services

Item {
    id: root

    required property int count

    readonly property var tabs: [
        {
            id: "all",
            label: Tr.tr("All")
        },
        {
            id: "static",
            label: Tr.tr("Pictures")
        },
        {
            id: "video",
            label: Tr.tr("Videos")
        },
        {
            id: "we",
            label: Tr.tr("Engine")
        },
        {
            id: "wallhaven",
            label: "Wallhaven"
        },
        {
            id: "workshop",
            label: "Workshop"
        },
        {
            id: "fav",
            icon: "favorite"
        }
    ]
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
    readonly property bool wallhaven: WallMeta.tab === "wallhaven"
    readonly property bool workshop: WallMeta.tab === "workshop"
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

    // Material 3 filter chip: secondaryContainer when on, outline when off
    component Chip: StyledRect {
        id: chip

        property bool on
        property string label
        property string icon

        signal clicked

        anchors.verticalCenter: parent?.verticalCenter
        implicitWidth: chipContent.implicitWidth + Tokens.padding.large * 2
        implicitHeight: chipContent.implicitHeight + Tokens.padding.small * 2
        radius: Tokens.rounding.full
        color: on ? Colours.palette.m3secondaryContainer : "transparent"
        border.width: on ? 0 : 1
        border.color: Colours.palette.m3outlineVariant

        StateLayer {
            radius: chip.radius
            color: Colours.palette.m3onSecondaryContainer
            onClicked: chip.clicked()
        }

        Item {
            id: chipContent

            anchors.centerIn: parent
            implicitWidth: chip.icon ? chipIcon.implicitWidth : chipText.implicitWidth
            implicitHeight: Math.max(chipIcon.implicitHeight, chipText.implicitHeight)

            MaterialIcon {
                id: chipIcon

                anchors.centerIn: parent
                visible: !!chip.icon
                text: chip.icon
                fill: chip.on ? 1 : 0
                color: chip.on ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
            }

            StyledText {
                id: chipText

                anchors.centerIn: parent
                visible: !chip.icon
                text: chip.label
                font: Tokens.font.label.medium
                color: chip.on ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
            }
        }
    }

    implicitWidth: row.implicitWidth + Tokens.spacing.large + hint.implicitWidth
    implicitHeight: row.implicitHeight

    Row {
        id: row

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.spacing.small

        Repeater {
            model: root.tabs

            Chip {
                required property var modelData

                on: WallMeta.tab === modelData.id
                label: modelData.label ?? ""
                icon: modelData.icon ?? ""
                onClicked: WallMeta.tab = on && modelData.id !== "all" ? "all" : modelData.id
            }
        }

        Item {
            implicitWidth: Tokens.spacing.medium
            implicitHeight: 1
        }

        Repeater {
            model: root.workshop ? 0 : 13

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

        Item {
            visible: root.wallhaven
            implicitWidth: Tokens.spacing.medium
            implicitHeight: 1
        }

        Repeater {
            model: root.wallhaven ? root.sorts : []

            Chip {
                required property var modelData

                on: Wallhaven.sorting === modelData.id
                label: modelData.label
                onClicked: Wallhaven.sorting = modelData.id
            }
        }

        Item {
            visible: root.wallhaven
            implicitWidth: Tokens.spacing.small
            implicitHeight: 1
        }

        Repeater {
            model: root.wallhaven ? root.cats : []

            Chip {
                required property string modelData
                required property int index

                on: Wallhaven.categories[index] === "1"
                label: modelData
                onClicked: {
                    // flip one category, never all three off
                    const c = Wallhaven.categories.split("");
                    c[index] = c[index] === "1" ? "0" : "1";
                    if (c.includes("1"))
                        Wallhaven.categories = c.join("");
                }
            }
        }

        Repeater {
            model: root.workshop ? root.wsSorts : []

            Chip {
                required property var modelData

                on: Workshop.sorting === modelData.id
                label: modelData.label
                onClicked: Workshop.sorting = modelData.id
            }
        }

        Item {
            visible: root.workshop
            implicitWidth: Tokens.spacing.small
            implicitHeight: 1
        }

        // Scenes / Videos: one of them stays on
        Chip {
            visible: root.workshop
            on: Workshop.scenes
            label: Tr.tr("Scenes")
            onClicked: if (Workshop.videos || !on)
                Workshop.scenes = !on
        }

        Chip {
            visible: root.workshop
            on: Workshop.videos
            label: Tr.tr("Videos")
            onClicked: if (Workshop.scenes || !on)
                Workshop.videos = !on
        }
    }

    StyledText {
        id: hint

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: row.right
        anchors.leftMargin: Tokens.spacing.large
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideLeft
        text: root.workshop ? (Workshop.error ? Workshop.error
                : Workshop.loading && !root.count ? Tr.tr("searching the Workshop…")
                : Workshop.message && Workshop.message !== "Download complete" ? Workshop.message
                : Tr.tr("%1  ·  ↵ download + apply  ·  shift ↵ download").arg(root.count))
            : !root.wallhaven ? Tr.tr("%1 of %2  ·  ←→ browse  ·  ↵ apply").arg(root.count).arg(WallMeta.entries.length)
            : Wallhaven.error ? Wallhaven.error
            : Wallhaven.loading && !root.count ? Tr.tr("searching wallhaven.cc…")
            : Tr.tr("%1  ·  ↵ download + apply  ·  shift ↵ download").arg(root.count)
        font: Tokens.font.label.small
        color: Colours.palette.m3outline
    }
}

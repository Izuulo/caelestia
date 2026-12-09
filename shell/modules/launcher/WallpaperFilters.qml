pragma ComponentBehavior: Bound

// Izuulo/caelestia: the filter row above the >wallpaper strip (rice piece 3, layout A).
// Tabs (All / Pictures / Videos / Engine / favourites), yomichi's colour buckets, and a count with key hints.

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
            id: "fav",
            icon: "favorite"
        }
    ]

    implicitWidth: row.implicitWidth + Tokens.spacing.large + hint.implicitWidth
    implicitHeight: row.implicitHeight

    Row {
        id: row

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.spacing.small

        Repeater {
            model: root.tabs

            StyledRect {
                id: chip

                required property var modelData
                readonly property bool on: WallMeta.tab === modelData.id

                implicitWidth: chipContent.implicitWidth + Tokens.padding.large * 2
                implicitHeight: chipContent.implicitHeight + Tokens.padding.small * 2
                radius: Tokens.rounding.full
                color: on ? Colours.palette.m3secondaryContainer : "transparent"
                border.width: on ? 0 : 1
                border.color: Colours.palette.m3outlineVariant

                StateLayer {
                    radius: chip.radius
                    color: Colours.palette.m3onSecondaryContainer
                    onClicked: WallMeta.tab = chip.on && chip.modelData.id !== "all" ? "all" : chip.modelData.id
                }

                Item {
                    id: chipContent

                    anchors.centerIn: parent
                    implicitWidth: chip.modelData.icon ? icon.implicitWidth : text.implicitWidth
                    implicitHeight: Math.max(icon.implicitHeight, text.implicitHeight)

                    MaterialIcon {
                        id: icon

                        anchors.centerIn: parent
                        visible: !!chip.modelData.icon
                        text: chip.modelData.icon ?? ""
                        fill: chip.on ? 1 : 0
                        color: chip.on ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
                    }

                    StyledText {
                        id: text

                        anchors.centerIn: parent
                        visible: !chip.modelData.icon
                        text: chip.modelData.label ?? ""
                        font: Tokens.font.label.medium
                        color: chip.on ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
                    }
                }
            }
        }

        Item {
            implicitWidth: Tokens.spacing.medium
            implicitHeight: 1
        }

        Repeater {
            model: 13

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

    StyledText {
        id: hint

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: row.right
        anchors.leftMargin: Tokens.spacing.large
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideLeft
        text: Tr.tr("%1 of %2  ·  ←→ browse  ·  ↵ apply").arg(root.count).arg(WallMeta.entries.length)
        font: Tokens.font.label.small
        color: Colours.palette.m3outline
    }
}

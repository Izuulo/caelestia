pragma ComponentBehavior: Bound

// Izuulo/caelestia: the filter row above the >wallpaper strip: All / Still / Animated, the count with key hints, and the
// download button that opens the download window (`>download `). Search does the rest: tags, names, colour names, fav.

import "items"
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
            label: Tr.tr("Still")
        },
        {
            id: "animated",
            label: Tr.tr("Animated")
        }
    ]

    signal downloadRequested

    implicitWidth: row.implicitWidth + Tokens.spacing.large + hint.implicitWidth + Tokens.spacing.large + download.implicitWidth
    implicitHeight: row.implicitHeight

    Row {
        id: row

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.spacing.small

        Repeater {
            model: root.tabs

            FilterChip {
                required property var modelData

                on: WallMeta.tab === modelData.id
                label: modelData.label
                onClicked: WallMeta.tab = on && modelData.id !== "all" ? "all" : modelData.id
            }
        }
    }

    FilterChip {
        id: download

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        icon: "download"
        label: Tr.tr("Get more")
        onClicked: root.downloadRequested()
    }

    StyledText {
        id: hint

        anchors.right: download.left
        anchors.rightMargin: Tokens.spacing.large
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: row.right
        anchors.leftMargin: Tokens.spacing.large
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideLeft
        text: Tr.tr("%1 of %2  ·  ←→ browse  ·  ↵ apply  ·  try: red, fav, video, a tag").arg(root.count).arg(WallMeta.entries.length)
        font: Tokens.font.label.small
        color: Colours.palette.m3outline
    }
}

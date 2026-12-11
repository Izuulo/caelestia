import QtQuick
import Caelestia.Config
import qs.components
import qs.services

// Izuulo/caelestia: one thumbnail in the download window's grid (a WallMeta Wallhaven / Workshop entry).
Item {
    id: root

    required property var modelData
    required property bool current
    readonly property string dlState: WallMeta.remoteState(modelData) // "local" | "downloading" | "error" | ""
    readonly property real dlProgress: WallMeta.remoteProgress(modelData)

    signal clicked

    StateLayer {
        radius: Tokens.rounding.large
        onClicked: root.clicked()
    }

    StyledClippingRect {
        id: thumb

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Tokens.padding.small
        height: width / 16 * 9
        color: Colours.tPalette.m3surfaceContainer
        radius: Tokens.rounding.large

        MaterialIcon {
            anchors.centerIn: parent
            text: "image"
            color: Colours.tPalette.m3outline
            fontStyle: Tokens.font.icon.extraLarge
        }

        // remote thumbnails: a plain Image, no Caelestia cache
        Image {
            anchors.fill: parent
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            source: root.modelData.path
            sourceSize.width: thumb.width * 2
        }

        // ✓ in the folder, hourglass while it comes, ! failed (click Download to retry); nothing when not yet saved
        StyledRect {
            visible: root.dlState !== ""
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: Tokens.padding.small
            implicitWidth: badge.implicitWidth + Tokens.padding.small * 2
            implicitHeight: badge.implicitHeight + Tokens.padding.small
            radius: Tokens.rounding.full
            color: Colours.tPalette.m3surfaceContainer

            MaterialIcon {
                id: badge

                anchors.centerIn: parent
                text: root.dlState === "local" ? "check_circle" : root.dlState === "downloading" ? "hourglass_top" : root.dlState === "error" ? "error" : ""
                fill: root.dlState === "local" ? 1 : 0
                color: root.dlState === "error" ? Colours.palette.m3error : Colours.palette.m3primary
            }
        }

        // download progress along the bottom of the thumbnail
        StyledRect {
            visible: root.dlState === "downloading"
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: Tokens.padding.small
            implicitHeight: 4
            implicitWidth: (thumb.width - Tokens.padding.small * 2) * root.dlProgress
            radius: Tokens.rounding.full
            color: Colours.palette.m3primary
        }
    }

    // the picked one
    Rectangle {
        anchors.fill: thumb
        radius: thumb.radius
        color: "transparent"
        border.width: root.current ? 3 : 0
        border.color: Colours.palette.m3primary
    }

    StyledText {
        visible: text !== ""
        anchors.top: thumb.bottom
        anchors.topMargin: Tokens.spacing.extraSmall
        anchors.left: thumb.left
        anchors.right: thumb.right
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        renderType: Text.QtRendering
        text: root.modelData.relativePath
        font: Tokens.font.label.medium
    }
}

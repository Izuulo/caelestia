import QtQuick
import Quickshell
import Caelestia.Config
import Caelestia.Models
import qs.components
import qs.components.effects
import qs.components.images
import qs.services

Item {
    id: root

    required property var modelData // FileSystemEntry, or a WallMeta entry (same path / relativePath)
    required property ScreenState screenState
    readonly property bool workshop: root.modelData.type === "workshop"
    readonly property bool remote: root.modelData.type === "wallhaven" || workshop
    // Wallhaven / Workshop: local, downloading (queued too), error, or "" (not here yet)
    readonly property string whState: {
        if (!remote)
            return "";
        const k = root.modelData.key;
        if (workshop) {
            const s = Workshop.status[k] ?? "";
            return Workshop.local[k] || s === "done" ? "local" : s === "queued" || s === "downloading" ? "downloading" : s === "error" || s === "auth_error" ? "error" : "";
        }
        return Wallhaven.local[k] ? "local" : Wallhaven.status[k] ?? "";
    }
    readonly property real dlProgress: workshop ? Workshop.progress[root.modelData.key] ?? 0 : Wallhaven.progress[root.modelData.key] ?? 0

    scale: 0.5
    opacity: 0
    z: PathView.z ?? 0 // qmllint disable missing-property

    Component.onCompleted: {
        scale = Qt.binding(() => PathView.isCurrentItem ? 1 : PathView.onPath ? 0.8 : 0);
        opacity = Qt.binding(() => PathView.onPath ? 1 : 0);
    }

    implicitWidth: image.width + Tokens.padding.medium * 2
    implicitHeight: image.height + label.height + Tokens.spacing.extraSmall + Tokens.padding.large + Tokens.padding.medium

    StateLayer {
        radius: Tokens.rounding.large
        onClicked: {
            if (root.modelData.type)
                WallMeta.apply(root.modelData);
            else
                Wallpapers.setWallpaper(root.modelData.path);
            root.screenState.launcher = false;
        }
    }

    Elevation {
        anchors.fill: image
        radius: image.radius
        opacity: root.PathView.isCurrentItem ? 1 : 0
        level: 4

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    StyledClippingRect {
        id: image

        anchors.horizontalCenter: parent.horizontalCenter
        y: Tokens.padding.large
        color: Colours.tPalette.m3surfaceContainer
        radius: Tokens.rounding.large

        implicitWidth: Tokens.sizes.launcher.wallpaperWidth
        implicitHeight: implicitWidth / 16 * 9

        MaterialIcon {
            anchors.centerIn: parent
            text: "image"
            color: Colours.tPalette.m3outline
            fontStyle: Tokens.font.icon.builders.extraLarge.scale(2).weight(Font.DemiBold).build()
        }

        // Wallhaven / Workshop results are remote thumbnails: a plain Image, no Caelestia cache
        Image {
            anchors.fill: parent
            visible: root.remote
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            source: root.remote ? root.modelData.path : ""
        }

        CachingImage {
            anchors.fill: parent
            visible: !root.remote
            path: root.remote ? "" : root.modelData.path
            smooth: !root.PathView.view.moving
            sourceSize: {
                const dpr = (QsWindow.window as QsWindow)?.devicePixelRatio ?? 1;
                return Qt.size(image.implicitWidth * dpr, image.implicitHeight * dpr);
            }
        }

        StyledRect {
            visible: (root.modelData.type ?? "static") !== "static" || (root.modelData.favourite ?? false)
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: Tokens.padding.small
            implicitWidth: badgeRow.implicitWidth + Tokens.padding.small * 2
            implicitHeight: badgeRow.implicitHeight + Tokens.padding.small
            radius: Tokens.rounding.full
            color: Colours.tPalette.m3surfaceContainer

            Row {
                id: badgeRow

                anchors.centerIn: parent
                spacing: Tokens.spacing.extraSmall

                MaterialIcon {
                    visible: root.modelData.favourite ?? false
                    text: "favorite"
                    fill: 1
                    color: Colours.palette.m3primary
                }
                MaterialIcon {
                    visible: (root.modelData.type ?? "static") !== "static" && !(root.workshop && root.whState !== "local" && root.whState !== "error")
                    // Wallhaven: ✓ in the folder, ↓ not yet (error = retry), a spinner-ish hourglass while it comes
                    text: root.remote ? (root.whState === "local" ? "check_circle" : root.whState === "downloading" ? "hourglass_top" : root.whState === "error" ? "error" : "download")
                        : root.modelData.type === "we" ? "animation" : "play_circle"
                    fill: root.whState === "local" ? 1 : 0
                    color: root.whState === "error" ? Colours.palette.m3error : Colours.palette.m3primary
                }
                // Workshop: ↓ and the size before it's here, the percentage while it comes
                StyledText {
                    visible: root.workshop && root.whState !== "local" && root.whState !== "error"
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.whState === "downloading" ? `${Math.round(root.dlProgress * 100)}%` : `↓ ${Workshop.size(root.modelData.size ?? 0) || "Workshop"}`
                    font: Tokens.font.label.medium
                    color: Colours.palette.m3onSurface
                }
            }
        }
    }

    // download progress along the bottom of the thumbnail
    StyledRect {
        visible: root.whState === "downloading"
        anchors.left: image.left
        anchors.bottom: image.bottom
        anchors.margins: Tokens.padding.small
        implicitHeight: 4
        implicitWidth: (image.width - Tokens.padding.small * 2) * root.dlProgress
        radius: Tokens.rounding.full
        color: Colours.palette.m3primary
    }

    StyledText {
        id: label

        anchors.top: image.bottom
        anchors.topMargin: Tokens.spacing.extraSmall
        anchors.horizontalCenter: parent.horizontalCenter

        width: image.width - Tokens.padding.medium * 2
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        renderType: Text.QtRendering
        text: root.modelData.relativePath
        font: Tokens.font.label.medium
    }

    Behavior on scale {
        Anim {}
    }

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }
}

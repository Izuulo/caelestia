import QtQuick
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Models
import qs.components
import qs.components.effects
import qs.components.images
import qs.services

Item {
    id: root

    required property var modelData // FileSystemEntry, or a WallMeta entry (same path / relativePath)
    required property ScreenState screenState

    // right-click arms a permanent delete (click to confirm, right-click again to cancel)
    property bool confirming: false
    readonly property bool deletable: ["static", "video", "we"].includes(modelData.type ?? "static")

    onModelDataChanged: confirming = false
    PathView.onIsCurrentItemChanged: if (!PathView.isCurrentItem) confirming = false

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

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: root.confirming = root.deletable && !root.confirming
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

        CachingImage {
            anchors.fill: parent
            path: root.modelData.path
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
                    visible: (root.modelData.type ?? "static") !== "static"
                    text: root.modelData.type === "we" ? "animation" : "play_circle"
                    color: Colours.palette.m3primary
                }
            }
        }
        StyledRect {
            anchors.fill: parent
            opacity: root.confirming ? 1 : 0
            visible: opacity > 0
            color: Qt.alpha(Colours.palette.m3errorContainer, 0.88)

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }

            StateLayer {
                color: Colours.palette.m3onErrorContainer
                disabled: !root.confirming
                onClicked: {
                    root.confirming = false;
                    WallMeta.remove(root.modelData);
                }
            }

            Column {
                anchors.centerIn: parent
                spacing: Tokens.spacing.extraSmall

                MaterialIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "delete_forever"
                    color: Colours.palette.m3onErrorContainer
                    fontStyle: Tokens.font.icon.builders.extraLarge.weight(Font.DemiBold).build()
                }
                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Tr.tr("Delete permanently?")
                    color: Colours.palette.m3onErrorContainer
                    font: Tokens.font.label.large
                }
                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Tr.tr("Click to confirm · right-click to cancel")
                    color: Colours.palette.m3onErrorContainer
                    font: Tokens.font.label.small
                }
            }
        }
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

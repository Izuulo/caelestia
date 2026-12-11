pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Components
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import qs.components
import qs.components.controls
import qs.components.widgets
import qs.services
import qs.utils

Item {
    id: root

    property real playerProgress: {
        const active = Players.active;
        return active?.length ? (active.position % active.length) / active.length : 0;
    }

    anchors.top: parent.top
    anchors.bottom: parent.bottom
    implicitWidth: Tokens.sizes.dashboard.mediaWidth

    Behavior on playerProgress {
        Anim {
            type: Anim.StandardLarge
        }
    }

    Timer {
        running: Players.active?.isPlaying ?? false
        interval: GlobalConfig.dashboard.mediaUpdateInterval
        triggeredOnStart: true
        repeat: true
        onTriggered: Players.active?.positionChanged()
    }

    // Our look: rounded-rect cover, straight progress line, borderless icons, block centred in the card.
    ColumnLayout {
        id: block

        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.small

        CoverArt {
            Layout.fillWidth: true
            Layout.preferredHeight: width
            cornerRadius: Tokens.rounding.small
        }

        StyledText {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.small

            animate: true
            horizontalAlignment: Text.AlignHCenter
            text: (Players.active?.trackTitle ?? Tr.tr("No media")) || Tr.tr("Unknown title")
            color: Colours.palette.m3onSurface
            font: Tokens.font.title.small
            elide: Text.ElideRight
        }

        StyledText {
            Layout.fillWidth: true

            animate: true
            horizontalAlignment: Text.AlignHCenter
            text: (Players.active?.trackAlbum ?? Tr.tr("No media")) || Tr.tr("Unknown album")
            color: Colours.palette.m3outline
            font: Tokens.font.body.small
            elide: Text.ElideRight
        }

        StyledText {
            Layout.fillWidth: true

            animate: true
            horizontalAlignment: Text.AlignHCenter
            text: (Players.active?.trackArtist ?? Tr.tr("No media")) || Tr.tr("Unknown artist")
            color: Colours.palette.m3secondary
            elide: Text.ElideRight
        }

        StyledRect {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.small
            Layout.preferredHeight: 4

            radius: Tokens.rounding.full
            color: Colours.palette.m3surfaceContainerHighest

            StyledRect {
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: parent.left

                implicitWidth: parent.width * root.playerProgress
                radius: Tokens.rounding.full
                color: Colours.palette.m3onSurface
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Tokens.spacing.large

            IconButton {
                type: IconButton.Text
                icon: "skip_previous"
                font: Tokens.font.icon.large
                inactiveOnColour: Colours.palette.m3onSurface
                disabled: !Players.active?.canGoPrevious
                onClicked: Players.active?.previous()
            }

            IconButton {
                type: IconButton.Text
                icon: Players.active?.isPlaying ? "pause" : "play_arrow"
                font: Tokens.font.icon.extraLarge
                inactiveOnColour: Colours.palette.m3onSurface
                disabled: !Players.active?.canTogglePlaying
                onClicked: Players.active?.togglePlaying()
            }

            IconButton {
                type: IconButton.Text
                icon: "skip_next"
                font: Tokens.font.icon.large
                inactiveOnColour: Colours.palette.m3onSurface
                disabled: !Players.active?.canGoNext
                onClicked: Players.active?.next()
            }
        }
    }
}

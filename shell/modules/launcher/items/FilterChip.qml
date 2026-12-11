import QtQuick
import Caelestia.Config
import qs.components
import qs.services

// Izuulo/caelestia: Material 3 filter chip (secondaryContainer when on, outline when off), shared by the strip's
// top row and the download window. Icon, label, or both.
StyledRect {
    id: chip

    property bool on
    property string label
    property string icon

    signal clicked

    anchors.verticalCenter: parent?.verticalCenter
    implicitWidth: content.implicitWidth + Tokens.padding.large * 2
    implicitHeight: content.implicitHeight + Tokens.padding.small * 2
    radius: Tokens.rounding.full
    color: on ? Colours.palette.m3secondaryContainer : "transparent"
    border.width: on ? 0 : 1
    border.color: Colours.palette.m3outlineVariant

    StateLayer {
        radius: chip.radius
        color: Colours.palette.m3onSecondaryContainer
        onClicked: chip.clicked()
    }

    Row {
        id: content

        anchors.centerIn: parent
        spacing: Tokens.spacing.extraSmall

        MaterialIcon {
            anchors.verticalCenter: parent.verticalCenter
            visible: !!chip.icon
            text: chip.icon
            fill: chip.on ? 1 : 0
            color: chip.on ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            visible: !!chip.label
            text: chip.label
            font: Tokens.font.label.medium
            color: chip.on ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
        }
    }
}

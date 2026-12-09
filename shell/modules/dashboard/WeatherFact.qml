import QtQuick
import Caelestia.Config
import qs.components
import qs.services

Row {
    id: root

    property string icon
    property string info

    spacing: Tokens.spacing.small

    MaterialIcon {
        anchors.verticalCenter: parent.verticalCenter
        text: root.icon
        fontStyle: Tokens.font.icon.medium
        color: Colours.palette.m3onSurfaceVariant
    }

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        text: root.info
        font: Tokens.font.body.medium
        color: Colours.palette.m3onSurface
    }
}

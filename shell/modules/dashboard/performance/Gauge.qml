import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

// One usage circle: ring with the percentage inside, the name under it, then a quiet detail line.
ColumnLayout {
    id: root

    required property string icon
    required property string label
    required property real value
    property string detail
    property color accent: Colours.palette.m3primary
    property int ringSize: 140
    property int ringStroke: 10
    property bool compact

    spacing: Tokens.spacing.small

    CircularProgress {
        Layout.alignment: Qt.AlignHCenter

        implicitSize: root.ringSize
        strokeWidth: root.ringStroke
        spacing: 0
        value: root.value
        fgColour: root.accent
        bgColour: Colours.palette.m3surfaceContainerHighest

        Behavior on clampedVal {
            Anim {}
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 0

            MaterialIcon {
                Layout.alignment: Qt.AlignHCenter
                visible: !root.compact
                text: root.icon
                color: Colours.palette.m3onSurfaceVariant
                fontStyle: Tokens.font.icon.medium
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: isNaN(root.value) ? "..." : Math.round(root.value * 100) + "%"
                color: Colours.palette.m3onSurface
                font: root.compact ? Tokens.font.title.small : Tokens.font.title.large
            }
        }
    }

    StyledText {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: Tokens.spacing.small
        text: root.label
        color: Colours.palette.m3onSurface
        font: Tokens.font.title.small
    }

    StyledText {
        Layout.alignment: Qt.AlignHCenter
        visible: root.detail !== ""
        text: root.detail
        color: Colours.palette.m3onSurfaceVariant
        font: Tokens.font.body.small
    }
}

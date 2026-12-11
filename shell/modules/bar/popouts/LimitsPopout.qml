import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

Column {
    id: root

    spacing: Tokens.spacing.large
    width: Tokens.sizes.bar.batteryWidth

    StyledText {
        text: "Claude limits"
        font: Tokens.font.body.medium
    }

    Limit {
        label: "5 hour window"
        value: ClaudeLimits.fiveHour
        resets: ClaudeLimits.fiveHourResets
        base: Colours.palette.m3primary
    }

    Limit {
        label: "Weekly"
        value: ClaudeLimits.week
        resets: ClaudeLimits.weekResets
        base: Colours.palette.m3tertiary
    }

    StyledText {
        visible: !ClaudeLimits.hasData
        width: parent.width
        wrapMode: Text.WordWrap
        text: "No Claude Code session has reported yet."
        color: Colours.palette.m3onSurfaceVariant
    }

    component Limit: ColumnLayout {
        id: limit

        required property string label
        required property real value
        required property real resets
        required property color base

        width: root.width
        spacing: Tokens.spacing.small

        RowLayout {
            Layout.fillWidth: true

            StyledText {
                Layout.fillWidth: true
                text: limit.label
                color: Colours.palette.m3onSurfaceVariant
            }

            StyledText {
                text: `${Math.round(limit.value * 100)}%`
                font: Tokens.font.body.medium
            }
        }

        StyledRect {
            Layout.fillWidth: true
            implicitHeight: 6
            radius: Tokens.rounding.full
            color: Qt.alpha(limit.base, 0.18)

            StyledRect {
                width: parent.width * Math.max(0, Math.min(1, limit.value))
                height: parent.height
                radius: Tokens.rounding.full
                color: {
                    const l = ClaudeLimits.level(limit.value);
                    return l === 2 ? Colours.palette.m3error : l === 1 ? "#f2b84b" : limit.base;
                }

                Behavior on width {
                    Anim {}
                }
            }
        }

        StyledText {
            visible: limit.resets > 0
            text: ClaudeLimits.countdown(limit.resets) === "reset" ? "Window reset" : `Resets in ${ClaudeLimits.countdown(limit.resets)}`
            color: Colours.palette.m3outline
            font: Tokens.font.body.small
        }
    }
}

import QtQuick
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

// Two rings for Claude's rate limits: outer = 5 hour window, inner = weekly.
// Hover (see Bar.checkPopout) opens popouts/ClaudeLimits.qml with the numbers.
StyledRect {
    id: root

    readonly property int ringStroke: 3
    readonly property int outerSize: Tokens.sizes.bar.innerWidth - Tokens.padding.extraSmall * 2
    readonly property int innerSize: outerSize - (ringStroke + 3) * 2

    function ringColour(base: color, v: real): color {
        const l = ClaudeLimits.level(v);
        return l === 2 ? Colours.palette.m3error : l === 1 ? "#f2b84b" : base;
    }

    implicitWidth: Tokens.sizes.bar.innerWidth
    implicitHeight: Tokens.sizes.bar.innerWidth

    color: Colours.tPalette.m3surfaceContainer
    radius: Tokens.rounding.full
    opacity: ClaudeLimits.hasData ? 1 : 0.5

    CircularProgress {
        anchors.centerIn: parent
        implicitSize: root.outerSize
        strokeWidth: root.ringStroke
        spacing: 0
        value: ClaudeLimits.fiveHour
        fgColour: root.ringColour(Colours.palette.m3primary, ClaudeLimits.fiveHour)
        bgColour: Qt.alpha(Colours.palette.m3primary, 0.18)

        Behavior on value {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    CircularProgress {
        anchors.centerIn: parent
        implicitSize: root.innerSize
        strokeWidth: root.ringStroke
        spacing: 0
        value: ClaudeLimits.week
        fgColour: root.ringColour(Colours.palette.m3tertiary, ClaudeLimits.week)
        bgColour: Qt.alpha(Colours.palette.m3tertiary, 0.18)

        Behavior on value {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }
}

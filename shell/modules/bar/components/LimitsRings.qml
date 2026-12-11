import QtQuick
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

// Two rings for Claude's rate limits, stacked: top = 5 hour window, bottom = weekly.
// Hover (see Bar.checkPopout) opens popouts/ClaudeLimits.qml with the numbers.
Item {
    id: root

    readonly property int ringStroke: 3
    readonly property int gap: Tokens.spacing.small
    readonly property int ringSize: Tokens.sizes.bar.innerWidth - Tokens.padding.small * 2

    function ringColour(base: color, v: real): color {
        const l = ClaudeLimits.level(v);
        return l === 2 ? Colours.palette.m3error : l === 1 ? "#f2b84b" : base;
    }

    implicitWidth: Tokens.sizes.bar.innerWidth
    implicitHeight: ringSize * 2 + gap
    opacity: ClaudeLimits.hasData ? 1 : 0.5

    CircularProgress {
        x: (root.width - root.ringSize) / 2
        implicitSize: root.ringSize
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
        x: (root.width - root.ringSize) / 2
        y: root.ringSize + root.gap
        implicitSize: root.ringSize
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

import "../performance"
import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services

// Claude Code's two rate-limit windows as two small circles, stacked: 5 hour on top, weekly below.
ColumnLayout {
    id: root

    function colour(base: color, v: real): color {
        const l = ClaudeLimits.level(v);
        return l === 2 ? Colours.palette.m3error : l === 1 ? "#f2b84b" : base;
    }

    spacing: Tokens.spacing.large
    opacity: ClaudeLimits.hasData ? 1 : 0.5

    Gauge {
        icon: "bolt"
        label: "5h"
        value: ClaudeLimits.fiveHour
        detail: ClaudeLimits.countdown(ClaudeLimits.fiveHourResets)
        accent: root.colour(Colours.palette.m3primary, ClaudeLimits.fiveHour)
        ringSize: 84
        ringStroke: 7
        compact: true
    }

    Gauge {
        icon: "calendar_view_week"
        label: "week"
        value: ClaudeLimits.week
        detail: ClaudeLimits.countdown(ClaudeLimits.weekResets)
        accent: root.colour(Colours.palette.m3tertiary, ClaudeLimits.week)
        ringSize: 84
        ringStroke: 7
        compact: true
    }
}

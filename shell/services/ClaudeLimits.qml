pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Claude Code's rate limits (5 hour + weekly window). Claude Code hands them to
// its statusline and ari keeps the newest copy per session in
// ~/.local/state/ari/sessions/<id>/usage.json, so the numbers move while a
// session is open and freeze at the last known value otherwise.
Singleton {
    id: root

    property real fiveHourUsed: 0 // 0..1
    property real weekUsed: 0
    property real fiveHourResets: 0 // unix seconds, 0 = unknown
    property real weekResets: 0
    property bool hasData: false

    readonly property real nowSec: Math.floor(clock.date.getTime() / 1000)
    // A window whose reset time has passed starts over at 0.
    readonly property real fiveHour: hasData && !(fiveHourResets && nowSec >= fiveHourResets) ? fiveHourUsed : 0
    readonly property real week: hasData && !(weekResets && nowSec >= weekResets) ? weekUsed : 0

    function level(v: real): int {
        return v >= 0.9 ? 2 : v >= 0.75 ? 1 : 0;
    }

    function countdown(resets: real): string {
        if (!resets)
            return "";
        const s = resets - nowSec;
        if (s <= 0)
            return "reset";
        const d = Math.floor(s / 86400);
        const h = Math.floor(s / 3600) % 24;
        const m = Math.floor(s / 60) % 60;
        return d > 0 ? `${d}d ${h}h` : h > 0 ? `${h}h ${m}m` : `${m}m`;
    }

    function parse(text: string): void {
        let rl;
        try {
            rl = JSON.parse(text).rate_limits;
        } catch (e) {
            return;
        }
        if (!rl)
            return;
        fiveHourUsed = (rl.five_hour?.used_percentage ?? 0) / 100;
        fiveHourResets = rl.five_hour?.resets_at ?? 0;
        weekUsed = (rl.seven_day?.used_percentage ?? 0) / 100;
        weekResets = rl.seven_day?.resets_at ?? 0;
        hasData = true;
    }

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    Process {
        id: reader

        command: ["sh", "-c", "f=$(ls -t \"${XDG_STATE_HOME:-$HOME/.local/state}\"/ari/sessions/*/usage.json 2>/dev/null | head -n1); [ -n \"$f\" ] && cat \"$f\""]
        stdout: StdioCollector {
            onStreamFinished: root.parse(text)
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: reader.running = true
    }
}

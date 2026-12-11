// Login screen surface styled after Caelestia's own lock (shell/modules/lock): blurred dimmed wallpaper, a 16:9
// glass panel that spins in from a lock tile, big two-tone clock, date, round avatar, pill password field.
// Standalone on purpose: the greeter runs system quickshell as the `greeter` user, without the Caelestia plugin,
// so the look is re-done here with plain QtQuick. Weather/media/notifications have no data before login and are
// left out; the side columns show a fetch block and live CPU / memory / disk instead.
// Data (copied to /var/lib/qs-greeter by sync.sh): scheme.json (Caelestia colours), wallpaper, face,
// GoogleSansFlex.ttf. Sizes and timings are Caelestia's defaults (plugin/src/Caelestia/Config/tokens.hpp).
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: root

    required property var lockRoot
    property bool isMain: true

    readonly property var c: lockRoot.scheme
    readonly property string sans: lockRoot.sansFamily
    readonly property string mono: "CaskaydiaCove NF"
    readonly property string icons: "Material Symbols Rounded"
    readonly property real glass: lockRoot.lightMode ? 0.7 : 0.5   // Caelestia transparency.base (+0.2 when light)

    readonly property real panelH: Math.round(height * 0.7)
    readonly property real panelW: Math.round(panelH * 16 / 9)
    readonly property real centerScale: Math.min(1, height / 1440)
    readonly property int centerWidth: 600 * centerScale

    property date now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    // ---- motion (Caelestia's M3 expressive curves) ----
    component Spatial: NumberAnimation { duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1] }
    component FastSpatial: NumberAnimation { duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1] }
    component Effects: NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.34, 0.8, 0.34, 1, 1, 1] }
    component Standard: NumberAnimation { duration: 400; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1] }
    component Icon: Text {
        property real size: 18
        property real fill: 0
        font.family: root.icons
        font.pointSize: size
        font.variableAxes: ({ "FILL": fill, "opsz": Math.min(48, Math.max(20, size * 1.33)) })
        color: root.c.onSurfaceVariant
        renderType: Text.NativeRendering
    }
    component Sans: Text {
        font.family: root.sans
        color: root.c.onSurface
    }

    // ---- background: wallpaper, blurred and dimmed (every screen) ----
    Item {
        id: background
        anchors.fill: parent
        opacity: 0
        layer.enabled: true
        layer.effect: MultiEffect { autoPaddingEnabled: false; blurEnabled: true; blur: 1; blurMax: 64; blurMultiplier: 1 }
        Rectangle { anchors.fill: parent; color: root.c.surface }   // until/unless the wallpaper loads
        Image {
            anchors.fill: parent
            source: root.lockRoot.wallpaper
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
        }
        Rectangle { anchors.fill: parent; color: "black"; opacity: 0.45 }
    }

    // typing works on whichever screen holds keyboard focus
    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => root.lockRoot.handleKey(event)
    }

    // ---- panel ----
    Item {
        id: panel

        readonly property int tile: lockIcon.implicitHeight + 64
        property real open: 0               // 0 = lock tile, 1 = full panel; bound so screen resizes still fit
        anchors.centerIn: parent
        width: tile + (root.panelW - tile) * open
        height: tile + (root.panelH - tile) * open
        visible: root.isMain
        rotation: 180
        scale: 0

        Rectangle {
            id: panelBg
            anchors.fill: parent
            radius: panel.tile / 4 + (12 - panel.tile / 4) * Math.min(1, panel.open)
            color: Qt.alpha(root.c.surface, root.glass)
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; blurMax: 15; shadowColor: Qt.alpha(root.c.shadow, 0.7) }
        }

        Icon {
            id: lockIcon
            anchors.centerIn: parent
            text: "lock"
            size: 36 * 4
            font.weight: Font.Bold
            color: root.c.onSurface
            rotation: 180
        }

        RowLayout {
            id: content
            anchors.centerIn: parent
            width: root.panelW - 32
            height: root.panelH - 32
            spacing: 40
            opacity: 0
            scale: 0

            Fetch { Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1 }
            Center { Layout.preferredWidth: root.centerWidth; Layout.fillWidth: false; Layout.fillHeight: true }
            Resources { Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1 }
        }
    }

    // spin in as a lock tile, then open into the full panel
    SequentialAnimation {
        running: true
        ParallelAnimation {
            Standard { target: background; property: "opacity"; to: 1; duration: 600 }
            FastSpatial { target: panel; property: "scale"; to: 1 }
            NumberAnimation { target: panel; property: "rotation"; to: 360; duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.3, 0, 1, 1, 1, 1] }
        }
        ParallelAnimation {
            NumberAnimation { target: lockIcon; property: "rotation"; to: 360; duration: 400; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] }
            Effects { target: lockIcon; property: "opacity"; to: 0 }
            Effects { target: content; property: "opacity"; to: 1 }
            Spatial { target: content; property: "scale"; to: 1 }
            Spatial { target: panel; property: "open"; to: 1 }
        }
    }

    // logging in: fold back into the lock tile and fade (shell.qml waits ~420 ms before launching)
    Connections {
        target: root.lockRoot
        function onUnlockingChanged() { if (root.lockRoot.unlocking) unlockAnim.start() }
    }
    ParallelAnimation {
        id: unlockAnim
        Spatial { target: panel; property: "open"; to: 0; duration: 350 }
        Spatial { target: content; property: "scale"; to: 0; duration: 350 }
        Effects { target: content; property: "opacity"; to: 0 }
        Effects { target: lockIcon; property: "opacity"; to: 1 }
        SequentialAnimation {
            PauseAnimation { duration: 150 }
            Standard { target: panel; property: "opacity"; to: 0; duration: 250 }
        }
    }

    // ================= center column =================
    component Center: ColumnLayout {
        spacing: 20

        // clock: hours in primary, minutes (and AM/PM) in secondary, Google Sans Flex squeezed to wdth 30
        Item {
            id: clock
            readonly property bool twelve: root.lockRoot.twelveHour
            readonly property var parts: Qt.formatTime(root.now, twelve ? "hh:mm:AP" : "hh:mm").split(":")
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 16
            implicitWidth: hours.width + minutes.width + 8
            implicitHeight: hourM.tightBoundingRect.height

            TextMetrics { id: hourM; text: hours.text; font: hours.font }
            TextMetrics { id: minM; text: minutes.text; font: minutes.font }
            TextMetrics { id: ampmM; text: ampm.text; font: ampm.font }

            Sans {
                id: hours
                y: -(hourM.tightBoundingRect.y - hourM.boundingRect.y)
                text: clock.parts[0] ?? ""
                color: root.c.primary
                font.pointSize: Math.max(1, Math.round(32 * 7 * root.centerScale))
                font.weight: Font.Medium
                font.variableAxes: ({ "wdth": 30, "wght": 500 })
            }
            Sans {
                id: minutes
                anchors.right: parent.right
                y: -(minM.tightBoundingRect.y - minM.boundingRect.y)
                text: clock.parts[1] ?? ""
                color: root.c.secondary
                font.pointSize: Math.max(1, Math.round(32 * (clock.twelve ? 3.8 : 7) * root.centerScale))
                font.weight: Font.Medium
                font.variableAxes: ({ "wdth": 30, "wght": 500 })
            }
            Sans {
                id: ampm
                visible: clock.twelve
                x: minutes.x + minM.tightBoundingRect.x + (minM.tightBoundingRect.width - ampmM.tightBoundingRect.width) / 2 - ampmM.tightBoundingRect.x
                y: hourM.tightBoundingRect.height - ampmM.tightBoundingRect.height - 16 - (ampmM.tightBoundingRect.y - ampmM.boundingRect.y)
                text: clock.parts[2] ?? ""
                font.pointSize: Math.max(1, Math.round(24 * 2 * root.centerScale))
                font.weight: Font.Medium
                font.variableAxes: ({ "wdth": 30, "wght": 500 })
            }
        }

        Sans {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatDate(root.now, "dddd • d MMM").toUpperCase()
            font.pointSize: 16
            font.weight: Font.DemiBold
            font.variableAxes: ({ "wght": 600 })
        }

        // avatar
        Item {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 48 * root.centerScale
            Layout.bottomMargin: 28 * root.centerScale
            implicitWidth: Math.round(root.centerWidth * 0.7)
            implicitHeight: implicitWidth

            Rectangle {
                id: pfpBg
                anchors.fill: parent
                radius: width / 2
                color: Qt.alpha(root.c.surfaceContainerHighest, root.glass)
            }
            Icon {
                anchors.centerIn: parent
                text: "person"
                size: Math.max(1, root.centerWidth / 4)
                visible: face.status !== Image.Ready
            }
            Image {
                id: face
                anchors.fill: parent
                source: "file://" + root.lockRoot.dataDir + "/face"
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(width * 2, height * 2)
                asynchronous: true
                cache: false
                visible: false
            }
            Rectangle { id: faceMask; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
            MultiEffect {
                anchors.fill: parent
                source: face
                maskEnabled: true
                maskSource: faceMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1
                visible: face.status === Image.Ready
            }
        }

        // password pill: lock icon, placeholder or dots, enter button
        Rectangle {
            id: pill
            readonly property bool typed: root.lockRoot.buffer.length > 0
            readonly property real scaleF: Math.max(0.8, root.centerScale)
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: {
                const w = root.centerWidth * 0.8
                return typed ? w : Math.min(w, placeholderM.width + inputRow.height * 2 + 24 + 24)
            }
            implicitHeight: inputRow.implicitHeight + 8 + 8
            radius: height / 2
            color: Qt.alpha(root.c.surfaceContainer, root.lockRoot.lightMode ? 0.8 : 0.6)
            Behavior on implicitWidth { Spatial {} }

            TextMetrics { id: placeholderM; text: placeholder.text; font: placeholder.font }

            RowLayout {
                id: inputRow
                anchors.fill: parent
                anchors.margins: 4
                spacing: 12

                Item {
                    Layout.fillHeight: true
                    implicitWidth: height
                    Icon {
                        id: stateIcon
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: 1
                        text: root.lockRoot.authenticating ? "progress_activity" : "lock"
                        size: 18 * pill.scaleF
                        RotationAnimation on rotation {
                            running: root.lockRoot.authenticating
                            from: 0; to: 360; duration: 900; loops: Animation.Infinite
                            onStopped: stateIcon.rotation = 0
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    Sans {
                        id: placeholder
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: 1
                        text: root.lockRoot.authenticating ? "Loading..." : "Enter your password"
                        color: root.lockRoot.authenticating ? root.c.secondary : root.c.outline
                        font.pointSize: Math.round(14 * pill.scaleF)
                        font.variableAxes: ({ "wdth": 110 })
                        opacity: pill.typed ? 0 : 1
                        Behavior on opacity { Effects {} }
                    }

                    Row {
                        id: dots
                        readonly property real d: 14 * 1.5 * 2 / 3
                        anchors.centerIn: parent
                        anchors.horizontalCenterOffset: width > parent.width ? -(width - parent.width) / 2 : 0
                        spacing: 4 + d / 2
                        Repeater {
                            model: root.lockRoot.buffer.length
                            Rectangle {
                                width: dots.d; height: dots.d; radius: dots.d / 2
                                color: root.c.onSurface
                                scale: 0
                                Component.onCompleted: scale = 1
                                Behavior on scale { FastSpatial {} }
                            }
                        }
                    }
                }

                Rectangle {
                    readonly property int s: { const h = enterIcon.implicitHeight + 8; return h % 2 ? h + 1 : h }
                    implicitWidth: s
                    implicitHeight: s
                    radius: s / 2
                    color: pill.typed ? root.c.primary : Qt.alpha(root.c.surfaceContainerHigh, 0.8)
                    Behavior on color { ColorAnimation { duration: 200 } }
                    Icon {
                        id: enterIcon
                        anchors.centerIn: parent
                        text: "arrow_forward"
                        size: 18 * pill.scaleF * 1.2
                        color: pill.typed ? root.c.onPrimary : root.c.onSurfaceVariant
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: pill.typed ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: root.lockRoot.tryUnlock()
                    }
                }
            }
        }

        // error / notice, flashed like Caelestia's StateMessage
        Sans {
            id: msg
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
            text: {
                const m = root.lockRoot.message
                if (m === "wrong password") return "Incorrect password. Please try again."
                return m.length ? m.charAt(0).toUpperCase() + m.slice(1) : ""
            }
            color: root.lockRoot.safeMode && !root.lockRoot.failures ? root.c.onSurfaceVariant : root.c.error
            font.pointSize: 12
            opacity: text.length ? 1 : 0
            scale: text.length ? 1 : 0.7
            Behavior on opacity { Effects {} }
            Behavior on scale { Spatial {} }
            Connections {
                target: root.lockRoot
                function onFailed() { flash.restart() }
            }
            SequentialAnimation {
                id: flash
                loops: 2
                NumberAnimation { target: msg; property: "opacity"; to: 0.3; duration: 200 }
                NumberAnimation { target: msg; property: "opacity"; to: 1; duration: 200 }
            }
        }

        Item { Layout.fillHeight: true }
    }

    // ================= left: fetch =================
    component Fetch: Item {
        id: fetch
        readonly property bool large: width > 400

        property string osName: "Linux"
        property string uptime: ""
        FileView {
            path: "/etc/os-release"
            blockLoading: true
            onLoaded: {
                const m = text().match(/^PRETTY_NAME="?([^"\n]*)"?/m) || text().match(/^NAME="?([^"\n]*)"?/m)
                if (m) fetch.osName = m[1]
            }
        }
        FileView { id: up; path: "/proc/uptime"; onLoaded: fetch.uptime = fetch.fmtUp(parseFloat(text())) }
        Timer { interval: 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: up.reload() }
        function fmtUp(s) {
            const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60)
            const p = []
            if (d) p.push(d + (d === 1 ? " day" : " days"))
            if (h) p.push(h + (h === 1 ? " hour" : " hours"))
            if (m || !p.length) p.push(m + (m === 1 ? " minute" : " minutes"))
            return p.join(", ")
        }

        ColumnLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: 28
            spacing: 8

            RowLayout {
                spacing: 12
                Rectangle {
                    implicitWidth: prompt.implicitWidth + 24
                    implicitHeight: prompt.implicitHeight + 16
                    radius: 12
                    color: root.c.primary
                    Text { id: prompt; anchors.centerIn: parent; text: ">"; font.family: root.mono; font.pointSize: 14; color: root.c.onPrimary }
                }
                Text { Layout.fillWidth: true; text: "cachyfetch.sh"; font.family: root.mono; font.pointSize: fetch.large ? 14 : 12; color: root.c.onSurface; elide: Text.ElideRight }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 12
                spacing: 28

                // distro logo, recoloured to primary
                Item {
                    visible: fetch.large
                    implicitWidth: lines.implicitHeight
                    implicitHeight: lines.implicitHeight
                    Image {
                        id: logo
                        anchors.fill: parent
                        source: "file:///usr/share/icons/cachyos.svg"
                        sourceSize: Qt.size(width * 2, height * 2)
                        fillMode: Image.PreserveAspectFit
                        visible: false
                        layer.enabled: true
                    }
                    Rectangle {
                        anchors.fill: parent
                        color: root.c.primary
                        layer.enabled: true
                        layer.effect: MultiEffect { maskEnabled: true; maskSource: logo; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
                    }
                }

                ColumnLayout {
                    id: lines
                    Layout.fillWidth: true
                    spacing: 12
                    Repeater {
                        model: ["OS  : " + fetch.osName, "WM  : Hyprland", "USER: " + root.lockRoot.user, "UP  : " + fetch.uptime]
                        Text {
                            required property string modelData
                            Layout.fillWidth: true
                            text: modelData
                            font.family: root.mono
                            font.pointSize: fetch.large ? 14 : 12
                            color: root.c.onSurface
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            Row {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 20
                spacing: 20
                Repeater {
                    model: 8
                    Rectangle {
                        required property int index
                        width: 28; height: 28; radius: 12
                        color: root.c["term" + index] ?? root.c.primary
                    }
                }
            }
        }
    }

    // ================= right: resources =================
    component Resources: Item {
        id: res
        property real cpu: 0
        property real mem: 0
        property real disk: 0
        property var lastCpu: null

        FileView {
            id: stat
            path: "/proc/stat"
            onLoaded: {
                const f = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number)
                const idle = f[3] + (f[4] || 0), total = f.reduce((a, b) => a + b, 0)
                if (res.lastCpu && total > res.lastCpu.total)
                    res.cpu = 1 - (idle - res.lastCpu.idle) / (total - res.lastCpu.total)
                res.lastCpu = { idle, total }
            }
        }
        FileView {
            id: meminfo
            path: "/proc/meminfo"
            onLoaded: {
                const t = text(), get = k => parseInt((t.match(new RegExp("^" + k + ":\\s+(\\d+)", "m")) || [0, 0])[1])
                const total = get("MemTotal")
                if (total) res.mem = 1 - get("MemAvailable") / total
            }
        }
        Process {
            id: df
            command: ["df", "--output=pcent", "/"]
            stdout: StdioCollector { onStreamFinished: { const m = text.match(/(\d+)%/); if (m) res.disk = parseInt(m[1]) / 100 } }
        }
        Timer {
            interval: 2000; running: true; repeat: true; triggeredOnStart: true
            onTriggered: { stat.reload(); meminfo.reload(); if (!df.running) df.running = true }
        }

        RowLayout {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 28
            anchors.leftMargin: 28
            anchors.rightMargin: 28
            spacing: 20
            Stat { icon: "memory"; value: res.cpu }
            Stat { icon: "memory_alt"; value: res.mem }
            Stat { icon: "hard_disk"; value: res.disk }
        }
    }

    component Stat: ColumnLayout {
        id: stat
        required property string icon
        required property real value
        Layout.fillWidth: true
        spacing: 4
        Icon { Layout.alignment: Qt.AlignHCenter; text: stat.icon; size: 22; color: root.c.onSurface }
        Sans {
            Layout.alignment: Qt.AlignHCenter
            text: Math.round(stat.value * 100) + "%"
            font.pointSize: 32 * 1.5
            font.weight: Font.Medium
            font.variableAxes: ({ "wdth": 30, "wght": 500 })
            color: root.c.onSurfaceVariant
        }
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 4
            implicitWidth: 96
            implicitHeight: 4
            radius: 2
            color: Qt.alpha(root.c.onSurface, 0.12)
            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, stat.value))
                height: parent.height
                radius: 2
                color: root.c.onSurfaceVariant
                Behavior on width { Standard {} }
            }
        }
    }
}

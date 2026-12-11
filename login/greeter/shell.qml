// Login screen (greetd greeter) styled after Caelestia's lock screen: CaelestiaSurface.qml, fed Caelestia's
// colours/wallpaper/avatar/font by sync.sh. (Before tsukiyo it reused yomichi's lock QML, login/lockscreen.)
// Runs inside a throwaway Hyprland as the `greeter` user (see hyprland.lua / session.sh), from
// /var/lib/qs-greeter. Typing the password + Enter logs `user` into Hyprland.
// Preview without greetd:   QS_LOCK_PREVIEW=1 QS_LOCK_PAM=ok|deny qs -p <dir>   (fake auth, opens a window)
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Greetd

ShellRoot {
    id: root

    readonly property bool preview: Quickshell.env("QS_LOCK_PREVIEW") === "1"
    readonly property string fakePam: Quickshell.env("QS_LOCK_PAM") ?? ""
    readonly property string dataDir: Quickshell.env("QS_GREETER_DATA") ?? "/var/lib/qs-greeter"
    readonly property string user: Quickshell.env("QS_GREETER_USER") ?? "@GREETER_USER@"  // sync.sh fills in the user
    // Plain start-hyprland when it isn't installed. One path, no arguments: greetd joins the command with spaces (user-session.sh).
    // safeMode: the last login ended within 10 s (this greeter started right after launching it), so this one starts
    // plain Hyprland instead of looping back here silently. tests/greeter.test.sh checks this line.
    readonly property var sessionCmd: safeMode ? ["start-hyprland"] : [root.dataDir + "/user-session.sh"]
    readonly property string cacheDir: Quickshell.env("XDG_CACHE_HOME") ?? "/var/cache/qs-greeter"
    property bool safeMode: false
    readonly property var sessionEnv: ["XDG_SESSION_TYPE=wayland", "XDG_CURRENT_DESKTOP=Hyprland", "XDG_SESSION_DESKTOP=Hyprland"]
    // The screen with the clock and password field: the landscape screen with the largest logical area (ties: leftmost,
    // then topmost), else the first screen; QS_LOCK_MAIN=<name> overrides. Re-evaluated when monitors come and go.
    // Same rule as menubar's lib/screens.js.
    readonly property string mainScreen: {
        const env = Quickshell.env("QS_LOCK_MAIN") ?? ""
        const all = Quickshell.screens
        if (env && all.some(s => s.name === env)) return env
        let best = null
        for (const s of all) {
            if (s.width < s.height) continue
            const a = s.width * s.height, b = best ? best.width * best.height : -1
            if (a > b || (a === b && (s.x < best.x || (s.x === best.x && s.y < best.y)))) best = s
        }
        return (best ?? all[0])?.name ?? ""
    }
    readonly property string wallpaper: "file://" + dataDir + "/wallpaper"
    readonly property string hintText: "type to log in"

    // ---- shared state (same interface LockSurface expects from the lock screen) ----
    property string buffer: ""
    property bool authenticating: false
    property bool unlocking: false
    property int failures: 0
    property string message: ""
    property real lastKey: 0
    signal failed()
    signal keyTyped()

    // Caelestia's Material 3 scheme (~/.local/state/caelestia/scheme.json, copied by sync.sh); keys without "#"
    property var scheme: ({
        primary: "#aec9eb", onPrimary: "#0c0e12", secondary: "#bcc7db", tertiary: "#d8bde3", surface: "#111318",
        surfaceContainer: "#1d2024", surfaceContainerHigh: "#272a2f", surfaceContainerHighest: "#32353a",
        onSurface: "#e2e2e9", onSurfaceVariant: "#c3c6cf", outline: "#8d9199", error: "#ffb4ab", shadow: "#000000"
    })
    property bool lightMode: false
    property bool twelveHour: Qt.locale().timeFormat(Locale.ShortFormat).toLowerCase().includes("a")
    readonly property string sansFamily: sansFont.status === FontLoader.Ready ? sansFont.name : "sans-serif"
    FontLoader { id: sansFont; source: "file://" + root.dataDir + "/GoogleSansFlex.ttf" }
    FileView {
        path: root.dataDir + "/scheme.json"
        blockLoading: true
        printErrors: false
        onLoaded: {
            try {
                const j = JSON.parse(text()), out = Object.assign({}, root.scheme)
                for (const k in j.colours) out[k] = "#" + j.colours[k]
                root.scheme = out
                root.lightMode = j.mode === "light"
            } catch (e) {}
        }
    }
    FileView {                              // {"twelveHour": bool}, from Caelestia's clockFormat / your locale
        path: root.dataDir + "/settings.json"
        blockLoading: true
        printErrors: false
        onLoaded: { try { const j = JSON.parse(text()); if (typeof j.twelveHour === "boolean") root.twelveHour = j.twelveHour } catch (e) {} }
    }
    FileView {
        id: lastLaunch
        path: root.cacheDir + "/last-launch"
        blockLoading: true
        blockWrites: true                   // written right before Greetd.launch quits qs
        printErrors: false
        onLoaded: {
            const t = parseInt(text())
            if (!root.preview && t > 0 && Date.now() - t < 10000) {
                root.safeMode = true
                root.message = "your last login closed at once: this one starts plain Hyprland"
            }
        }
    }

    function handleKey(event) {
        if (unlocking) return
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            tryUnlock()
        } else if (event.key === Qt.Key_Escape) {
            buffer = ""
        } else if (event.key === Qt.Key_Backspace) {
            buffer = (event.modifiers & Qt.ControlModifier) ? "" : buffer.slice(0, -1)
        } else if (event.text.length > 0 && event.text.charCodeAt(0) >= 32 && !authenticating) {
            buffer += event.text
        } else {
            return
        }
        lastKey = Date.now()
        message = ""
        keyTyped()
        event.accepted = true
    }

    // ---- auth ----
    function tryUnlock() {
        if (buffer.length === 0 || authenticating) return
        authenticating = true
        message = ""
        if (preview) { fakeAuth.start(); return }
        if (!Greetd.available) { fail("greetd not available"); return }
        // a session from an earlier failed try may still be open; start clean every time
        if (Greetd.state !== GreetdState.Inactive) Greetd.cancelSession()
        Greetd.createSession(user)          // -> authMessage asks for the password -> respond()
    }
    function fail(msg) {
        authenticating = false
        failures += 1
        buffer = ""
        message = msg
        failed()
    }
    function finishUnlock() {
        unlocking = true
        launchTimer.start()
    }
    Timer {
        id: launchTimer
        interval: 420                       // let the exit animation play
        onTriggered: {
            if (root.preview) { Qt.quit(); return }
            lastLaunch.setText(String(Date.now()))
            Greetd.launch(root.sessionCmd, root.sessionEnv, true)   // quits qs; session.sh then stops Hyprland
        }
    }

    Connections {
        target: Greetd
        enabled: !root.preview
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (responseRequired) Greetd.respond(root.buffer)
            else if (error && message.length > 0) root.message = message   // e.g. pam_faillock "account locked"
            else Greetd.respond("")                                            // info message: acknowledge
        }
        function onAuthFailure(message) {
            root.fail(message && message.length > 0 && !/auth/i.test(message) ? message : "wrong password")
        }
        function onReadyToLaunch() {
            root.authenticating = false
            root.finishUnlock()
        }
        function onError(error) {
            Greetd.cancelSession()
            root.fail("greetd: " + error)
        }
    }

    Timer {
        id: fakeAuth
        interval: 700
        onTriggered: {
            if (root.fakePam === "ok") { root.authenticating = false; root.finishUnlock() }
            else root.fail("wrong password")
        }
    }

    // ---- one full-screen layer per monitor; UI only on the main one, same as the lock ----
    Variants {
        model: root.preview ? [] : Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: (modelData?.name ?? "") === root.mainScreen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
            WlrLayershell.namespace: "qs-greeter"
            color: "black"
            CaelestiaSurface { anchors.fill: parent; lockRoot: root; isMain: (modelData?.name ?? "") === root.mainScreen }
        }
    }

    Loader {
        active: root.preview
        sourceComponent: FloatingWindow {
            implicitWidth: 1600
            implicitHeight: 900
            title: "greeter preview"
            color: "black"
            CaelestiaSurface { anchors.fill: parent; lockRoot: root; isMain: true }
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components.misc

Scope {
    id: root

    property alias lock: lock

    // The screen that gets the login UI; every other screen shows only the dimmed, blurred wallpaper.
    // Same rule as yomichi's lock screen and menubar: the landscape screen with the largest logical area
    // (ties: leftmost, then topmost), else the first screen. QS_LOCK_MAIN=<name> overrides.
    readonly property string mainScreen: {
        const env = Quickshell.env("QS_LOCK_MAIN") ?? "";
        const all = Quickshell.screens;
        if (env && all.some(s => s.name === env))
            return env;
        let best = null;
        for (const s of all) {
            if (s.width < s.height)
                continue;
            const a = s.width * s.height;
            const b = best ? best.width * best.height : -1;
            if (a > b || (a === b && (s.x < best.x || (s.x === best.x && s.y < best.y))))
                best = s;
        }
        return (best ?? all[0])?.name ?? "";
    }

    WlSessionLock {
        id: lock

        signal unlock

        LockSurface {
            lock: lock
            pam: pam
            isMain: screen?.name === root.mainScreen
        }
    }

    Pam {
        id: pam

        lock: lock
    }

    Loader {
        asynchronous: true
        active: true
        onLoaded: active = false

        // Force a load of a screencopy so the one in the lock works
        // My guess is the ICC backend loads async on first request, which if the lock is
        // the first request it fails to capture (because it's async and the compositor
        // refuses capture when locked)
        sourceComponent: ScreencopyView {
            captureSource: Quickshell.screens[0]
        }
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "lock"
        description: "Lock the current session"
        onPressed: lock.locked = true
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "unlock"
        description: "Unlock the current session"
        onPressed: lock.unlock()
    }

    IpcHandler {
        function lock(): void {
            lock.locked = true;
        }

        function unlock(): void {
            lock.unlock();
        }

        function isLocked(): bool {
            return lock.locked;
        }

        target: "lock"
    }
}

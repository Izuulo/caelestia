pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.components.containers
import qs.services

// Izuulo/caelestia: a smooth light <-> dark switch. bin/caelestia (the wrapper) calls `hold` right before a change that
// flips the mode: every screen is captured once and shown on top (click-through) so the screen looks unchanged while
// kitty, GTK/Qt apps, borders and the shell all switch underneath. `release` then fades the old picture out, which
// shows the new look as one crossfade. A 3 s guard removes the overlay even if the wrapper never calls `release`.
Scope {
    id: root

    property bool active
    property bool fading
    property int have // screens whose capture has arrived

    function reset(): void {
        guard.stop();
        endTimer.stop();
        fading = false;
        active = false;
        have = 0;
    }

    LazyLoader {
        active: root.active

        Variants {
            model: Screens.screens

            StyledWindow {
                id: win

                required property ShellScreen modelData

                screen: modelData
                name: "themefade"
                WlrLayershell.exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                mask: empty

                anchors.top: true
                anchors.bottom: true
                anchors.left: true
                anchors.right: true

                Region {
                    id: empty
                }

                ScreencopyView {
                    anchors.fill: parent
                    captureSource: win.screen
                    live: false
                    visible: hasContent
                    opacity: root.fading ? 0 : 1

                    onHasContentChanged: {
                        if (hasContent)
                            root.have++;
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 600
                            easing.type: Easing.InOutQuad
                        }
                    }
                }
            }
        }
    }

    Timer {
        id: guard

        interval: 3000
        onTriggered: root.reset()
    }

    Timer {
        id: endTimer

        interval: 700
        onTriggered: root.reset()
    }

    IpcHandler {
        function hold(): void {
            root.reset();
            root.active = true;
            guard.start();
        }

        function ready(): bool {
            return root.active && root.have >= Screens.screens.length;
        }

        function release(): void {
            if (!root.active)
                return;
            root.fading = true;
            endTimer.restart();
        }

        target: "themefade"
    }
}

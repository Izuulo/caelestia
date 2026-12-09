pragma Singleton

import QtQuick
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services
import qs.modules.nexus

Singleton {
    id: root

    // The screen to size the window for: the focused monitor's. A FloatingWindow's own
    // `screen` is whatever Qt thinks is first (a rotated monitor here), not where the
    // compositor maps the window, which made it larger than the screen it opened on.
    function activeScreen(): var {
        const mon = Hypr.focusedMonitor;
        return Quickshell.screens.find(s => Hypr.monitorFor(s) === mon) ?? null;
    }

    function create(parent: Item, props: var): void {
        nexusComp.createObject(parent ?? dummy, Object.assign({
            targetScreen: activeScreen()
        }, props ?? {}));
    }

    QtObject {
        id: dummy
    }

    Component {
        id: nexusComp

        FloatingWindow {
            id: win

            property var targetScreen: null
            readonly property var sizeScreen: targetScreen ?? screen

            color: Colours.tPalette.m3surface
            surfaceFormat.opaque: false

            onVisibleChanged: {
                if (!visible)
                    destroy();
            }

            implicitWidth: nexus.implicitWidth
            implicitHeight: nexus.implicitHeight

            minimumSize.width: contentItem.Tokens.sizes.nexus.minWidth
            minimumSize.height: contentItem.Tokens.sizes.nexus.minHeight

            contentItem.Config.screen: sizeScreen.name
            contentItem.Tokens.screen: sizeScreen.name

            title: Tr.tr("Nexus — %1").arg(PageRegistry.pages[nexus.nState.currentPageIdx].label)

            Nexus {
                id: nexus

                anchors.fill: parent
                nState.screen: win.sizeScreen
                nState.isWindow: true
                onClose: win.destroy()
            }

            Behavior on color {
                CAnim {}
            }
        }
    }
}

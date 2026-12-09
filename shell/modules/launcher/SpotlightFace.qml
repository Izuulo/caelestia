import QtQuick
import Quickshell.Widgets
import qs.services

// Spotlight's FaceHost (it loads plugins/<id>/Face.qml for the engine's open face and handles Esc / the guide key)
// inside the drawer. FaceHost's sp and api are required properties, so it is created with setSource, not `source`.
Item {
    id: root

    // The drawer's corner radius: the face reaches the drawer's top corners, so they are rounded off here
    property real rounding: 0

    readonly property var host: loader.item

    implicitWidth: host ? host.implicitWidth : 0
    implicitHeight: host ? host.implicitHeight : 0

    ClippingRectangle {
        anchors.fill: parent
        color: "transparent"
        topLeftRadius: root.rounding
        topRightRadius: root.rounding

        Loader {
            id: loader

            anchors.fill: parent
            focus: true
        }
    }

    Component.onCompleted: {
        if (Spotlight.ready)
            loader.setSource("file://" + Spotlight.dir + "/FaceHost.qml", {
                sp: Spotlight.engine,
                api: Spotlight.engine.api
            });
    }
}

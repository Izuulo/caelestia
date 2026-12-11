import QtQuick
import Quickshell
import Quickshell.Widgets
import Caelestia.Config
import qs.components
import qs.services

Item {
    id: root

    required property var modelData
    required property ScreenState screenState

    // Spotlight icons: a theme name, an absolute path, or "". iconPath(name, true) gives "" when the theme lacks the icon,
    // so those rows fall through to their Nerd Font glyph, and without one to a generic Material icon.
    readonly property string iconSource: {
        const i = root.modelData?.icon ?? "";
        if (!i)
            return "";
        return i.startsWith("/") ? "file://" + i : Quickshell.iconPath(i, true);
    }

    implicitHeight: Tokens.sizes.launcher.itemHeight

    anchors.left: parent?.left
    anchors.right: parent?.right

    StateLayer {
        radius: Tokens.rounding.large
        onClicked: {
            Spotlight.activate(root.modelData, {});
            if (!root.modelData?.keepOpen && !root.modelData?.face)
                root.screenState.launcher = false;
        }
    }

    Item {
        anchors.fill: parent
        anchors.leftMargin: Tokens.padding.medium
        anchors.rightMargin: Tokens.padding.medium
        anchors.margins: Tokens.padding.small

        IconImage {
            id: icon

            visible: root.iconSource !== ""
            asynchronous: true
            source: root.iconSource
            implicitSize: parent.height * 0.8

            anchors.verticalCenter: parent.verticalCenter
        }

        StyledText {
            id: glyph

            visible: root.iconSource === "" && text !== ""
            text: root.modelData?.glyph || ""
            font.family: "JetBrainsMono Nerd Font"
            font.pointSize: Tokens.font.body.medium.pointSize * 1.6
            color: Colours.palette.m3primary
            width: parent.height * 0.8
            horizontalAlignment: Text.AlignHCenter

            anchors.verticalCenter: parent.verticalCenter
        }

        MaterialIcon {
            id: fallback

            visible: root.iconSource === "" && !glyph.visible
            text: "search"
            color: Colours.palette.m3primary
            fontStyle: Tokens.font.icon.builders.large.scale(1.3).build()
            width: parent.height * 0.8
            horizontalAlignment: Text.AlignHCenter

            anchors.verticalCenter: parent.verticalCenter
        }

        Item {
            readonly property real lead: icon.visible ? icon.width : (glyph.visible ? glyph.width : fallback.width)

            anchors.left: parent.left
            anchors.leftMargin: lead + Tokens.spacing.medium
            anchors.verticalCenter: parent.verticalCenter

            implicitWidth: parent.width - lead
            implicitHeight: name.implicitHeight + (sub.visible ? sub.implicitHeight : 0)

            StyledText {
                id: name

                text: root.modelData?.title ?? ""
                font: Tokens.font.body.medium
                elide: Text.ElideRight
                width: parent.implicitWidth - Tokens.rounding.extraLargeIncreased
            }

            StyledText {
                id: sub

                visible: text !== ""
                text: root.modelData?.subtitle ?? ""
                font: Tokens.font.body.small
                color: Colours.palette.m3outline
                elide: Text.ElideRight
                width: parent.implicitWidth - Tokens.rounding.extraLargeIncreased

                anchors.top: name.bottom
            }
        }
    }
}

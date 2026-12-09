pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import qs.components
import qs.components.effects
import qs.components.widgets
import qs.services
import qs.utils

StyledRect {
    id: root

    readonly property real fontScale: {
        const diff = width / 391 - 1; // 391 is the width at 1080 height screen
        return 1 + Math.pow(Math.abs(diff), 0.8) * Math.sign(diff);
    }

    implicitHeight: layout.implicitHeight + layout.anchors.margins * 2
    radius: Tokens.rounding.medium
    color: "transparent"

    ServiceRef {
        service: Cpu
    }

    ServiceRef {
        service: Memory
    }

    ServiceRef {
        service: Storage
    }

    RowLayout {
        id: layout

        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.large

        Resource {
            id: cpu

            icon: "memory"
            value: Strings.percentOne(Cpu.percentage)
            fillValue: Cpu.percentage
            colour: Colours.palette.m3primary
            fillColour: Qt.alpha(Colours.palette.m3primary, 0.3)
            subText: Units.formatSensorTemp(Cpu.temperature)
            subColour: Cpu.temperature > 90 ? Colours.palette.m3error : Colours.palette.m3onSurfaceVariant
        }

        Resource {
            icon: "memory_alt"
            value: Strings.percentOne(Memory.percentage)
            fillValue: Memory.percentage
            colour: Colours.palette.m3tertiary
            fillColour: Qt.alpha(Colours.palette.m3tertiary, 0.3)
        }

        Resource {
            icon: "hard_disk"
            value: Strings.percentOne(Storage.percentage)
            fillValue: Storage.percentage
            colour: Colours.palette.m3secondary
            fillColour: Qt.alpha(Colours.palette.m3secondary, 0.4)
        }
    }

    // Our look: no card behind each gauge; the level is a thin straight line under the number.
    component Resource: Item {
        id: res

        required property string icon
        required property string value
        required property color colour
        property color fillColour
        property real fillValue: -1
        property string subText
        property color subColour: Colours.palette.m3onSurfaceVariant

        Layout.fillWidth: true
        implicitHeight: width

        ColumnLayout {
            anchors.centerIn: parent
            spacing: -Tokens.spacing.extraSmall

            MaterialIcon {
                Layout.alignment: Qt.AlignHCenter
                text: res.icon
                color: Colours.palette.m3onSurface
                fontStyle: Tokens.font.icon.builders.medium.scale(root.fontScale).build()
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: res.value
                color: res.colour
                font: Tokens.font.headline.builders.large.scale(root.fontScale).width(50).build()
            }

            StyledRect {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Tokens.spacing.small
                Layout.preferredWidth: res.width * 0.6
                Layout.preferredHeight: 4
                visible: res.fillValue >= 0

                radius: Tokens.rounding.full
                color: Colours.palette.m3surfaceContainerHighest

                StyledRect {
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left

                    implicitWidth: parent.width * Math.max(0, Math.min(1, res.fillValue))
                    radius: Tokens.rounding.full
                    color: res.colour
                }
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                visible: res.subText !== ""
                text: res.subText
                color: res.subColour
                font: Tokens.font.title.builders.small.scale(root.fontScale).width(50).build()
            }
        }

        Behavior on fillValue {
            Anim {}
        }
    }
}

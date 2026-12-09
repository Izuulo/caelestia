import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services
import qs.utils

// Our look, small: today's weather with its three facts stacked beside it, then five days.
Item {
    id: root

    implicitWidth: 440
    implicitHeight: layout.implicitHeight + Tokens.padding.extraLarge * 2
    Component.onCompleted: Weather.reload()

    ColumnLayout {
        id: layout

        anchors.fill: parent
        anchors.margins: Tokens.padding.extraLarge
        spacing: Tokens.spacing.extraLarge

        // Now
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Tokens.spacing.extraLarge

            MaterialIcon {
                Layout.alignment: Qt.AlignVCenter
                text: Weather.icon
                fontStyle: Tokens.font.icon.builders.extraLarge.scale(2.5).build()
                color: Colours.palette.m3onSurface
                animate: true
            }

            ColumnLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: -Tokens.spacing.small

                StyledText {
                    text: Weather.temp
                    font: Tokens.font.body.builders.large.size(28 * 1.75).weight(Font.Medium).build()
                    color: Colours.palette.m3onSurface
                }

                StyledText {
                    Layout.leftMargin: Tokens.padding.extraSmall
                    text: Weather.description
                    font: Tokens.font.body.medium
                    color: Colours.palette.m3onSurfaceVariant
                }
            }

            ColumnLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: Tokens.spacing.small

                WeatherFact {
                    icon: "air"
                    info: Weather.windSpeed ? Tr.tr("%1 km/h").arg(Weather.windSpeed) : "--"
                }
                WeatherFact {
                    icon: "thermostat"
                    info: Weather.feelsLike
                }
                WeatherFact {
                    icon: "water_drop"
                    info: Strings.percent(Weather.humidity)
                }
            }
        }

        // Five days
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            Repeater {
                model: (Weather.forecast ?? []).slice(0, 5)

                ColumnLayout {
                    id: day

                    required property int index
                    required property var modelData

                    Layout.fillWidth: true
                    spacing: Tokens.spacing.extraSmall

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: day.index === 0 ? Tr.trCtx("Today", "forecast column") : new Date(day.modelData.date).toLocaleDateString(Qt.locale(), "ddd")
                        font: Tokens.font.body.small
                        color: Colours.palette.m3onSurfaceVariant
                    }

                    MaterialIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: day.modelData.icon
                        fontStyle: Tokens.font.icon.large
                        color: Colours.palette.m3onSurface
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Weather.formatTemp(day.modelData.maxTempC, true)
                        font: Tokens.font.body.builders.small.weight(Font.DemiBold).build()
                        color: Colours.palette.m3onSurface
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Weather.formatTemp(day.modelData.minTempC, true)
                        font: Tokens.font.body.small
                        color: Colours.palette.m3onSurfaceVariant
                        opacity: 0.7
                    }
                }
            }
        }
    }
}

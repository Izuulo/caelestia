import "performance"
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import qs.components
import qs.utils
import qs.services

Item {
    id: root

    implicitWidth: placeholder.active ? Tokens.sizes.dashboard.perfPlaceholderWidth : content.implicitWidth + Tokens.padding.extraLarge * 2
    implicitHeight: placeholder.active ? placeholder.implicitHeight + Tokens.padding.extraLarge * 2 : content.implicitHeight + Tokens.padding.extraLarge * 2

    Loader {
        id: placeholder

        anchors.centerIn: parent
        active: !Config.dashboard.performance.showCpu && !(Config.dashboard.performance.showGpu && Gpu.type !== GpuType.None) && !Config.dashboard.performance.showMemory && !Config.dashboard.performance.showStorage && !(UPower.displayDevice.isLaptopBattery && Config.dashboard.performance.showBattery)
        asynchronous: true

        sourceComponent: ColumnLayout {
            spacing: Tokens.spacing.medium

            MaterialIcon {
                Layout.alignment: Qt.AlignHCenter
                text: "tune"
                fontStyle: Tokens.font.icon.builders.extraLarge.scale(2).build()
                color: Colours.palette.m3onSurfaceVariant
            }

            StyledText {
                Layout.topMargin: -Tokens.spacing.small
                Layout.alignment: Qt.AlignHCenter
                text: Tr.tr("No widgets enabled")
                font: Tokens.font.title.large
                color: Colours.palette.m3onSurface
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: Tr.tr("Enable widgets in the dashboard settings")
                font: Tokens.font.body.small
                color: Colours.palette.m3onSurfaceVariant
            }
        }
    }

    // Our look: one row of usage circles, nothing else. Percentage first, then the name, then a quiet detail line.
    RowLayout {
        id: content

        anchors.centerIn: parent
        spacing: Tokens.spacing.extraLarge
        visible: !placeholder.active

        Loader {
            active: Config.dashboard.performance.showCpu
            visible: active
            sourceComponent: Gauge {
                icon: "memory"
                label: Tr.tr("CPU")
                value: Cpu.percentage
                detail: Units.formatSensorTemp(Cpu.temperature)

                ServiceRef {
                    service: Cpu
                }
            }
        }

        Loader {
            active: Config.dashboard.performance.showGpu && Gpu.type !== GpuType.None
            visible: active
            sourceComponent: Gauge {
                icon: "desktop_windows"
                label: Tr.tr("GPU")
                value: Gpu.percentage
                detail: Units.formatSensorTemp(Gpu.temperature)

                ServiceRef {
                    service: Gpu
                }
            }
        }

        Loader {
            active: Config.dashboard.performance.showMemory
            visible: active
            sourceComponent: Gauge {
                icon: "memory_alt"
                label: Tr.tr("Memory")
                value: Memory.percentage
                detail: Units.formatKibUsage(Memory.used, Memory.total)

                ServiceRef {
                    service: Memory
                }
            }
        }

        Loader {
            active: Config.dashboard.performance.showStorage
            visible: active
            sourceComponent: Gauge {
                icon: "hard_disk"
                label: Tr.tr("Storage")
                value: Storage.percentage
                detail: Storage.primaryDisk ? Units.formatKibUsage(Storage.primaryDisk.used, Storage.primaryDisk.total) : Tr.tr("No disks detected")

                ServiceRef {
                    service: Storage
                }
            }
        }

        Loader {
            active: UPower.displayDevice.isLaptopBattery && Config.dashboard.performance.showBattery
            visible: active
            sourceComponent: Gauge {
                icon: "battery_full"
                label: Tr.tr("Battery")
                value: UPower.displayDevice.percentage
            }
        }
    }
}

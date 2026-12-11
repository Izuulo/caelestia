import "dash"
import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.filedialog
import qs.services

// Our look: profile + name and calendar, media, and the two Claude usage circles stacked.
RowLayout {
    id: root

    required property ScreenState screenState
    required property FileDialog facePicker

    spacing: Tokens.spacing.medium

    ColumnLayout {
        Layout.fillHeight: true
        spacing: Tokens.spacing.medium

        Item {
            Layout.preferredWidth: Tokens.sizes.dashboard.userWidth
            Layout.preferredHeight: 120

            User {
                id: user

                screenState: root.screenState
                facePicker: root.facePicker
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: calendar.implicitHeight

            Calendar {
                id: calendar

                screenState: root.screenState
            }
        }
    }

    Item {
        Layout.preferredWidth: media.implicitWidth
        Layout.fillHeight: true

        Media {
            id: media
        }
    }

    ClaudeRings {
        Layout.alignment: Qt.AlignVCenter
    }
}

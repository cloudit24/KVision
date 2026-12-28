import QtQuick 2.12
import CCTV_Viewer.Themes 1.0

// Button of the live view bar: an icon, with its name beside it for the main ones.
SettingsButton {
    property bool alert: false // red: something needs attention

    quiet: true
    danger: alert
    focusPolicy: Qt.TabFocus
}

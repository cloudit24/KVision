import QtQuick 2.12
import QtQuick.Controls 2.12
import CCTV_Viewer.Themes 1.0

// On/off switch in the theme's colours.
Switch {
    id: control
    spacing: 10
    font.pixelSize: Theme.textSize

    indicator: Rectangle {
        implicitWidth: 40
        implicitHeight: 22
        x: control.leftPadding
        y: (control.height - height) / 2
        radius: height / 2
        color: control.checked ? Theme.accent : Theme.panel
        border.color: control.visualFocus || control.checked ? Theme.accent : Theme.edge
        border.width: control.visualFocus ? 2 : 1

        Rectangle {
            width: 16
            height: 16
            radius: 8
            x: control.checked ? parent.width - width - 3 : 3
            anchors.verticalCenter: parent.verticalCenter
            color: control.checked ? Theme.accentInk : Theme.muted
        }
    }

    contentItem: Text {
        leftPadding: control.indicator.width + control.spacing
        text: control.text
        font: control.font
        color: control.enabled ? Theme.ink : Theme.muted
        verticalAlignment: Text.AlignVCenter
        wrapMode: Text.WordWrap
    }
}

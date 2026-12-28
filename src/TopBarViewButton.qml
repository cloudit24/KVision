import QtQuick 2.12
import QtQuick.Controls 2.12
import CCTV_Viewer.Themes 1.0

// One view in the live view bar. The line below it shows the active view, or the colour chosen for it.
Button {
    id: control
    focusPolicy: Qt.NoFocus
    property int layoutIndex: -1
    property bool isActive: false
    property bool showNvrIcon: false
    property string badgeColor: ""
    property bool isSearchHighlighted: false
    property int buttonHeight: 52
    property int horizontalPad: 12

    implicitHeight: buttonHeight
    height: buttonHeight
    topPadding: 0
    bottomPadding: 0
    leftPadding: horizontalPad
    rightPadding: horizontalPad
    hoverEnabled: true

    contentItem: Row {
        spacing: 8

        Icon {
            visible: control.showNvrIcon
            name: "nvr"
            size: 18
            color: label.color
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            id: label
            text: control.text
            color: control.isActive || control.hovered ? Theme.ink : Theme.muted
            font.pixelSize: Theme.textSize
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    background: Rectangle {
        color: control.isActive ? Theme.select : (control.hovered ? Theme.hover : "transparent")
        border.color: Theme.accent
        border.width: control.isSearchHighlighted ? 2 : 0

        Rectangle {
            visible: control.isActive || control.badgeColor !== ""
            anchors.bottom: parent.bottom
            width: parent.width
            height: 3
            color: control.badgeColor !== "" ? control.badgeColor : Theme.accent
        }
    }
}

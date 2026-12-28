import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import CCTV_Viewer.Themes 1.0

Button {
    id: control
    property bool isPrimary: false
    property bool isCeladon: false
    property bool isSmall: false
    property bool isMini: false
    property bool isTransparent: false
    property string iconSource: ""
    property ThemePalette colors: Theme // Theme.overlay where the surroundings are always dark
    readonly property bool accented: isPrimary || isCeladon
    property real cornerRadius: -1
    
    implicitHeight: isMini ? 26 : (isSmall ? 32 : Theme.controlHeight)
    implicitWidth: text === "" ? implicitHeight : (leftPadding + contentItem.implicitWidth + rightPadding)
    
    // Layout properties to maintain size in layout containers
    Layout.minimumWidth: implicitWidth
    Layout.minimumHeight: implicitHeight
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight
    Layout.fillWidth: false
    Layout.fillHeight: false
    
    // Add extra padding for pill shape if it contains both text and icon
    leftPadding: text !== "" ? (iconSource !== "" ? (isMini ? 8 : (isSmall ? 12 : 14)) : (isMini ? 10 : 14)) : 0
    rightPadding: text !== "" ? (isMini ? 10 : 14) : 0
    topPadding: 0
    bottomPadding: 0

    contentItem: Item {
        implicitWidth: contentRow.implicitWidth
        implicitHeight: contentRow.implicitHeight
        
        Row {
            id: contentRow
            spacing: isMini ? 2 : 4
            anchors.centerIn: parent
            
            Image {
                source: control.iconSource
                visible: control.iconSource !== ""
                width: control.text !== "" ? (control.isMini ? 10 : (control.isSmall ? 12 : 16)) : (control.isMini ? 16 : (control.isSmall ? 22 : 24))
                height: control.text !== "" ? (control.isMini ? 10 : (control.isSmall ? 12 : 16)) : (control.isMini ? 16 : (control.isSmall ? 22 : 24))
                sourceSize: Qt.size(width, height)
                anchors.verticalCenter: parent.verticalCenter
            }
            
            Text {
                text: control.text
                visible: control.text !== ""
                font.weight: control.accented ? Font.DemiBold : Font.Normal
                font.pixelSize: control.isMini || control.isSmall ? 13 : Theme.textSize
                color: control.accented ? control.colors.accentInk : control.colors.ink
                verticalAlignment: Text.AlignVCenter
            }
        }
    }

    background: Rectangle {
        radius: control.cornerRadius >= 0 ? control.cornerRadius : Theme.radius
        color: control.accented ? (control.hovered || control.pressed ? control.colors.accentHover : control.colors.accent)
             : control.pressed ? control.colors.line
             : control.hovered ? control.colors.hover : (control.isTransparent ? "transparent" : control.colors.panel)
        border.color: control.visualFocus ? control.colors.accent : control.colors.edge
        border.width: control.visualFocus ? 2 : (control.accented ? 0 : 1)
    }
}

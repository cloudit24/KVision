import QtQuick 2.12
import QtQuick.Controls 2.12

// Action button for the settings window. "selected" marks the active choice in a row of options.
Button {
    id: root

    property bool selected: false
    property bool accent: false

    implicitHeight: 32
    leftPadding: 14
    rightPadding: 14

    contentItem: Text {
        text: root.text
        color: !root.enabled ? "#8898a6" : (root.accent ? "#0f151b" : (root.selected ? "#00f5d4" : "white"))
        font.pixelSize: 12
        font.bold: true
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    background: Rectangle {
        color: !root.enabled ? "#141a21"
             : root.accent ? (root.hovered ? "#55efc4" : "#2ecc71")
             : (root.pressed ? "#121214" : (root.hovered ? "#3a4550" : "#1c242c"))
        radius: 6
        border.color: root.selected || root.visualFocus || (root.hovered && root.enabled) ? "#00f5d4" : "#2a3540"
        border.width: root.selected ? 2 : 1
    }
}

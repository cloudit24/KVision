import QtQuick 2.12
import QtQuick.Controls 2.12

// Framed group with the look of the other groups on the settings pages.
GroupBox {
    id: root

    background: Rectangle {
        color: "#141a21"
        border.color: "#2a3540"
        border.width: 1
        radius: 8
    }
    label: Text {
        text: root.title
        color: "#00f5d4"
        font.bold: true
        font.pixelSize: 12
    }
}

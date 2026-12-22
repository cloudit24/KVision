import QtQuick 2.12
import QtQuick.Controls 2.12

// Text field with the look of the other fields on the settings pages.
TextField {
    id: root

    implicitHeight: 30
    selectByMouse: true
    color: enabled ? "white" : "#8898a6"
    font.pixelSize: 12
    background: Rectangle {
        color: "#0f151b"
        radius: 4
        border.color: root.activeFocus ? "#ff7a00" : "#2a3540"
        border.width: 1
    }
}

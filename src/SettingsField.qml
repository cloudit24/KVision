import QtQuick 2.12
import QtQuick.Controls 2.12
import CCTV_Viewer.Themes 1.0

// Text field with the look of the other fields on the settings pages.
TextField {
    id: root

    implicitHeight: Theme.controlHeight
    selectByMouse: true
    color: enabled ? Theme.ink : Theme.muted
    font.pixelSize: Theme.textSize
    background: Rectangle {
        color: Theme.field
        radius: Theme.radius
        border.color: root.activeFocus ? Theme.accent : Theme.edge
        border.width: root.activeFocus ? 2 : 1
    }
}

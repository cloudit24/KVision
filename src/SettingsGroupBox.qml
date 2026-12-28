import QtQuick 2.12
import QtQuick.Controls 2.12
import CCTV_Viewer.Themes 1.0

// Framed group with the look of the other groups on the settings pages.
GroupBox {
    id: root

    topPadding: 8 + (title !== "" ? implicitLabelHeight + spacing : 8)

    background: Rectangle {
        color: Theme.panel
        border.color: Theme.line
        border.width: 1
        radius: Theme.radius
    }
    padding: 16
    spacing: 8
    label: Text {
        x: root.leftPadding
        width: root.availableWidth
        topPadding: 12
        elide: Text.ElideRight
        text: root.title
        color: Theme.ink
        font.weight: Font.DemiBold
        font.pixelSize: Theme.textSize
    }
}

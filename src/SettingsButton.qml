import QtQuick 2.12
import QtQuick.Controls 2.12
import CCTV_Viewer.Themes 1.0

// Standard button. "accent" is the one main action of a screen, "selected" the active choice in a row.
Button {
    id: root

    property bool selected: false
    property bool accent: false
    property bool quiet: false
    property bool danger: false
    property string iconName: ""
    property string toolTip: ""

    readonly property color inkColor: accent ? Theme.accentInk : (danger ? Theme.bad : Theme.ink)

    readonly property int iconSpace: iconName !== "" ? 28 : 0

    implicitHeight: Theme.controlHeight
    implicitWidth: text === "" ? implicitHeight : iconSpace + label.implicitWidth + leftPadding + rightPadding
    padding: 0
    leftPadding: text === "" ? 0 : 12
    rightPadding: leftPadding
    opacity: enabled ? 1.0 : 0.55
    hoverEnabled: true

    contentItem: Item {
        Row {
            anchors.centerIn: parent
            spacing: 8

            Icon {
                visible: root.iconName !== ""
                name: root.iconName
                color: root.inkColor
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                id: label
                visible: root.text !== ""
                text: root.text
                color: root.inkColor
                font.pixelSize: Theme.textSize
                font.weight: root.accent ? Font.DemiBold : Font.Normal
                elide: Text.ElideRight
                width: Math.min(implicitWidth, Math.max(0, root.width - root.leftPadding * 2 - root.iconSpace))
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    background: Rectangle {
        radius: Theme.radius
        color: root.accent ? (root.hovered || root.down ? Theme.accentHover : Theme.accent)
             : root.down ? Theme.line
             : root.selected ? Theme.select
             : root.hovered ? Theme.hover : "transparent"
        border.width: root.visualFocus ? 2 : (root.accent || (root.quiet && !root.selected) ? 0 : 1)
        border.color: root.visualFocus || root.selected ? Theme.accent : Theme.edge
    }

    ToolTip.delay: Compact.toolTipDelay
    ToolTip.timeout: Compact.toolTipTimeout
    ToolTip.visible: toolTip !== "" && hovered
    ToolTip.text: toolTip
}

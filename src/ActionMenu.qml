import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import CCTV_Viewer.Themes 1.0

// Menu of actions: [{ icon, text, danger, visible, run }]. Items placed inside it come below the actions.
Popup {
    id: root

    property var actions: []
    default property alias extra: extraColumn.data

    padding: 4
    width: Math.max(230, column.implicitWidth + padding * 2)

    background: Rectangle {
        color: Theme.panel
        border.color: Theme.edge
        radius: Theme.radius
    }

    contentItem: ColumnLayout {
        id: column
        spacing: 0

        Repeater {
            model: root.actions

            delegate: Button {
                id: row

                visible: modelData.visible !== false
                implicitHeight: Theme.controlHeight
                implicitWidth: rowContent.implicitWidth + 24
                Layout.fillWidth: true
                padding: 0
                hoverEnabled: true

                contentItem: Item {
                    Row {
                        id: rowContent
                        x: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        Icon {
                            name: modelData.icon
                            color: modelData.danger ? Theme.bad : Theme.ink
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: modelData.text
                            color: modelData.danger ? Theme.bad : Theme.ink
                            font.pixelSize: Theme.textSize
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }
                background: Rectangle {
                    radius: 4
                    color: row.hovered || row.visualFocus ? Theme.hover : "transparent"
                }
                onClicked: {
                    root.close();
                    // Functions do not survive the copy into modelData, so take it from the list.
                    root.actions[index].run();
                }
            }
        }

        ColumnLayout {
            id: extraColumn
            spacing: 4
            Layout.fillWidth: true
        }
    }
}

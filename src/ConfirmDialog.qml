import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import CCTV_Viewer.Themes 1.0

Dialog {
    id: rootDialog
    modal: true
    parent: Overlay.overlay
    anchors.centerIn: parent
    width: 380

    leftPadding: 16
    rightPadding: 16
    topPadding: 16
    bottomPadding: 16

    property string message: ""
    property string iconSource: "qrc:/images/icon-warning.svg"
    property string confirmButtonText: qsTr("LNG_00020")
    property string cancelButtonText: qsTr("LNG_00019")
    property bool isDanger: true

    background: Rectangle {
        color: Theme.panel
        border.color: Theme.line
        border.width: 1
        radius: 8
    }

    header: Rectangle {
        color: Theme.field
        height: 42
        implicitHeight: 42
        radius: 8

        // Prevent bottom corners from rounding in the header
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 4
            color: Theme.field
        }

        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 1
            color: Theme.hover
        }

        Text {
            anchors.fill: parent
            anchors.leftMargin: 16
            text: rootDialog.title
            color: Theme.ink
            font.bold: true
            font.pixelSize: 13
            verticalAlignment: Text.AlignVCenter
        }
    }

    contentItem: RowLayout {
        spacing: 16

        Image {
            source: rootDialog.iconSource
            Layout.preferredWidth: 28
            Layout.preferredHeight: 28
            fillMode: Image.PreserveAspectFit
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            text: rootDialog.message
            color: Theme.ink
            font.pixelSize: 13
            wrapMode: Text.Wrap
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
        }
    }

    footer: Rectangle {
        implicitHeight: 48
        color: Theme.field
        border.color: Theme.line
        border.width: 1

        // Round only bottom corners
        radius: 8
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 1
            height: 4
            color: Theme.field
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 8

            Item { Layout.fillWidth: true }

            Button {
                id: cancelBtn
                text: rootDialog.cancelButtonText
                Layout.preferredWidth: 80
                Layout.preferredHeight: 30

                contentItem: Text {
                    text: cancelBtn.text
                    font.bold: true
                    color: cancelBtn.pressed ? Theme.muted : Theme.ink
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle {
                    color: cancelBtn.pressed ? Theme.hover : (cancelBtn.hovered ? Theme.hover : Theme.panel)
                    radius: 6
                    border.color: Theme.line
                }
                onClicked: rootDialog.reject()
            }

            Button {
                id: confirmBtn
                text: rootDialog.confirmButtonText
                Layout.preferredWidth: 80
                Layout.preferredHeight: 30

                contentItem: Text {
                    text: confirmBtn.text
                    font.bold: true
                    color: Theme.accentInk
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle {
                    color: confirmBtn.pressed ? (rootDialog.isDanger ? Theme.bad : Theme.accent) : (confirmBtn.hovered ? (rootDialog.isDanger ? Theme.bad : Theme.accent) : (rootDialog.isDanger ? Theme.bad : Theme.accent))
                    radius: 6
                }
                onClicked: rootDialog.accept()
            }
        }
    }
}

import QtQuick 2.12
import QtQuick.Window 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import CCTV_Viewer.Core 1.0
import CCTV_Viewer.Themes 1.0

ThemedWindow {
    id: warningWindow
    visible: true
    width: 380
    height: 150
    minimumWidth: 380
    minimumHeight: 150
    maximumWidth: 380
    maximumHeight: 150
    color: Theme.panel
    title: qsTr("LNG_00003") + AppInfo.nameSuffix

    flags: Qt.Window | Qt.CustomizeWindowHint | Qt.WindowTitleHint | Qt.WindowCloseButtonHint

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Header
        Rectangle {
            Layout.fillWidth: true
            height: 42
            color: Theme.field

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Theme.hover
            }

            Text {
                anchors.fill: parent
                anchors.leftMargin: 16
                text: warningWindow.title
                color: Theme.ink
                font.bold: true
                font.pixelSize: 13
                verticalAlignment: Text.AlignVCenter
            }
        }

        // Content
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 16
            spacing: 16

            Image {
                source: "qrc:/images/icon-warning.svg"
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                fillMode: Image.PreserveAspectFit
                Layout.alignment: Qt.AlignVCenter
            }

            Text {
                text: qsTr("LNG_00002")
                color: Theme.ink
                font.pixelSize: 13
                wrapMode: Text.Wrap
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
            }
        }

        // Footer
        Rectangle {
            Layout.fillWidth: true
            height: 48
            color: Theme.field

            Rectangle {
                anchors.top: parent.top
                width: parent.width
                height: 1
                color: Theme.hover
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                anchors.topMargin: 8
                anchors.bottomMargin: 8

                Item { Layout.fillWidth: true }

                Button {
                    id: closeBtn
                    text: qsTr("LNG_00001")
                    Layout.preferredWidth: 80
                    Layout.preferredHeight: 30

                    contentItem: Text {
                        text: closeBtn.text
                        font.bold: true
                        color: Theme.ink
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }

                    background: Rectangle {
                        color: closeBtn.pressed ? Theme.bad : (closeBtn.hovered ? Theme.bad : Theme.bad)
                        radius: 4
                    }

                    onClicked: {
                        Qt.quit();
                    }
                }
            }
        }
    }
}

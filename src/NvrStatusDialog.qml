import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import CCTV_Viewer.Hikvision 1.0
import QtQuick.Window 2.12
import CCTV_Viewer.Themes 1.0

Dialog {
    id: nvrStatusDialog
    modal: true
    anchors.centerIn: parent
    width: 520
    height: Math.min(Math.max(implicitHeight, 380), Screen.height * 0.85)

    leftPadding: 16
    rightPadding: 16
    topPadding: 16
    bottomPadding: 16

    onAboutToShow: {
        NvrStatusManager.reorderCheckedRecorders();
        if (!NvrStatusManager.isChecking && NvrStatusManager.monitoringEnabled && NvrStatusManager.hasConfiguredRecorders) {
            NvrStatusManager.checkNow();
        }
    }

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
            anchors.left: parent.left
            anchors.leftMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            text: qsTr("LNG_00110")
            color: Theme.ink
            font.bold: true
            font.pixelSize: 13
        }
    }

    contentItem: ColumnLayout {
        spacing: 12

        // Checking / Loading State Indicator
        RowLayout {
            visible: NvrStatusManager.isChecking
            Layout.fillWidth: true
            spacing: 8
            Layout.alignment: Qt.AlignHCenter

            BusyIndicator {
                id: checkingSpinner
                running: NvrStatusManager.isChecking
                Layout.preferredWidth: 20
                Layout.preferredHeight: 20
            }

            Text {
                text: qsTr("LNG_00109")
                color: Theme.muted
                font.pixelSize: 13
            }
        }

        // List Frame when recorders are present
        Frame {
            visible: recorderListView.count > 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitHeight: recorderListView.contentHeight + topPadding + bottomPadding
            background: Rectangle {
                color: Theme.field
                border.color: Theme.line
                border.width: 1
                radius: 6
            }
            padding: 6

            ListView {
                id: recorderListView
                anchors.fill: parent
                clip: true
                model: NvrStatusManager.checkedRecorders
                spacing: 8

                ScrollBar.vertical: StyledScrollBar {
                    id: recorderScrollBar
                }

                delegate: Rectangle {
                    width: recorderListView.width - (recorderScrollBar.visible ? 16 : 0)
                    implicitHeight: recorderColumn.implicitHeight + 20
                    color: Theme.panel
                    border.color: modelData.hasError ? Theme.bad : Theme.line
                    border.width: 1
                    radius: 6

                    ColumnLayout {
                        id: recorderColumn
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 10
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            // Status Dot
                            Rectangle {
                                width: 8
                                height: 8
                                radius: 4
                                color: modelData.hasError ? Theme.bad : Theme.ok
                                Layout.alignment: Qt.AlignVCenter
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Layout.alignment: Qt.AlignVCenter

                                Text {
                                    text: modelData.name + " (" + modelData.ip + ")"
                                    color: Theme.ink
                                    font.bold: true
                                    font.pixelSize: 13
                                    Layout.fillWidth: true
                                }

                                Text {
                                    text: qsTr("LNG_00108") + (modelData.lastCheck ? modelData.lastCheck : qsTr("LNG_00107"))
                                    color: Theme.muted
                                    font.pixelSize: 13
                                    Layout.fillWidth: true
                                }
                            }

                            CheckBox {
                                text: qsTr("LNG_00106")
                                checked: modelData.muted
                                onClicked: {
                                    NvrStatusManager.setRecorderMuted(modelData.name, checked)
                                }
                                Layout.alignment: Qt.AlignVCenter
                            }

                            // OK / BŁĄD Badge
                            Rectangle {
                                width: 54
                                height: 20
                                radius: 4
                                color: modelData.hasError ? Theme.badTint : Theme.okTint
                                border.color: modelData.hasError ? Theme.bad : Theme.ok
                                border.width: 1
                                Layout.alignment: Qt.AlignVCenter

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.hasError ? qsTr("LNG_00105") : qsTr("LNG_00104")
                                    color: modelData.hasError ? Theme.bad : Theme.ok
                                    font.bold: true
                                    font.pixelSize: 13
                                }
                            }
                        }

                        // Specific recorder errors
                        Repeater {
                            model: modelData.hasError ? modelData.errors : []
                            delegate: RowLayout {
                                Layout.fillWidth: true
                                Layout.leftMargin: 18
                                spacing: 6

                                Text {
                                    text: "•"
                                    color: Theme.bad
                                    font.bold: true
                                    font.pixelSize: 13
                                }

                                Text {
                                    text: modelData.target ? (modelData.target + ": " + modelData.details) : modelData.details
                                    color: Theme.bad
                                    font.pixelSize: 13
                                    wrapMode: Text.WordWrap
                                    Layout.fillWidth: true
                                }
                            }
                        }
                    }
                }

                ScrollIndicator.vertical: ScrollIndicator {}
            }
        }

        // Placeholder State when there are no records
        ColumnLayout {
            visible: recorderListView.count === 0 && !NvrStatusManager.isChecking
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12
            Layout.alignment: Qt.AlignVCenter

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: 48
                height: 48
                radius: 24
                color: Theme.field
                border.color: Theme.line
                border.width: 2

                Text {
                    anchors.centerIn: parent
                    text: "i"
                    color: Theme.muted
                    font.bold: true
                    font.pixelSize: 24
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: qsTr("LNG_00103")
                color: Theme.ink
                font.pixelSize: 13
                font.bold: true
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: qsTr("LNG_00102")
                color: Theme.muted
                font.pixelSize: 13
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }

    footer: Rectangle {
        implicitHeight: 48
        color: Theme.field
        border.color: Theme.line
        border.width: 1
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

            Button {
                id: checkNowBtn
                text: qsTr("LNG_00101")
                leftPadding: 14
                rightPadding: 14
                Layout.minimumWidth: 120
                Layout.preferredHeight: 30
                enabled: !NvrStatusManager.isChecking

                contentItem: Text {
                    text: checkNowBtn.text
                    font.bold: true
                    color: checkNowBtn.enabled ? Theme.ink : Theme.muted
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle {
                    color: checkNowBtn.pressed ? Theme.hover : (checkNowBtn.hovered ? Theme.hover : Theme.panel)
                    radius: 4
                    border.color: Theme.accent
                    border.width: 1
                }
                onClicked: {
                    NvrStatusManager.checkNow();
                }
            }

            Item { Layout.fillWidth: true }

            Button {
                id: closeBtn
                text: qsTr("LNG_00100")
                leftPadding: 14
                rightPadding: 14
                Layout.minimumWidth: 84
                Layout.preferredHeight: 30

                contentItem: Text {
                    text: closeBtn.text
                    font.bold: true
                    color: Theme.ink
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle {
                    color: closeBtn.pressed ? Theme.hover : (closeBtn.hovered ? Theme.hover : Theme.panel)
                    radius: 4
                    border.color: Theme.line
                    border.width: 1
                }
                onClicked: nvrStatusDialog.close()
            }
        }
    }
}

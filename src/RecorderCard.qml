import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import CCTV_Viewer.Themes 1.0

// One recorder on the Recorders page: status, a picture from each camera, and what can be done with it.
Item {
    id: root

    property var recorder: ({})
    property int position: 0
    property int count: 1
    property bool signedIn: false
    property var status: null            // entry of NvrStatusManager.checkedRecorders, or null
    property var thumbnailProgress: null // { completed, total, percent } while pictures are being made
    property bool canCreateView: false

    signal openView()
    signal openCameraList()
    signal openWebPage()
    signal edit()
    signal createView()
    signal togglePtz()
    signal move(int offset)
    signal removeRequested()

    readonly property var cameras: (recorder.cameras || []).filter(function(cam) { return cam && cam.disabled !== true; })
    readonly property bool encrypted: String(recorder.streamKey || "").trim() !== ""
    readonly property bool hasProblem: !!(status && status.hasError)
    readonly property int tileColumns: Math.max(2, Math.floor((width + 4) / 144))
    readonly property int shownTiles: cameras.length <= tileColumns * 2 ? cameras.length : tileColumns * 2 - 1

    implicitHeight: body.implicitHeight + 40

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.line
    }

    component Fact: Row {
        property alias icon: factIcon.name
        property alias text: factText.text
        property color color: Theme.ink
        spacing: 8

        Icon { id: factIcon; color: parent.color; anchors.verticalCenter: parent.verticalCenter }
        Text { id: factText; color: parent.color; font.pixelSize: Theme.textSize; anchors.verticalCenter: parent.verticalCenter }
    }

    ColumnLayout {
        id: body
        y: 16
        width: parent.width
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            ColumnLayout {
                spacing: 0
                Layout.fillWidth: true

                Text {
                    text: root.recorder.name || root.recorder.ip
                    color: Theme.ink
                    font.pixelSize: Theme.headingSize
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    visible: !!root.recorder.name
                    text: root.recorder.ip
                    color: Theme.muted
                    font.pixelSize: Theme.textSize
                }
            }

            SettingsButton {
                text: qsTr("LNG_S0119")
                Layout.alignment: Qt.AlignTop
                enabled: root.cameras.length > 0
                onClicked: root.openView()
            }
            SettingsButton {
                text: qsTr("LNG_S0120")
                Layout.alignment: Qt.AlignTop
                onClicked: root.edit()
            }
            SettingsButton {
                id: moreButton
                iconName: "more"
                quiet: true
                selected: moreMenu.visible
                toolTip: qsTr("LNG_S0103")
                Layout.alignment: Qt.AlignTop
                onClicked: moreMenu.visible ? moreMenu.close() : moreMenu.open()

                ActionMenu {
                    id: moreMenu
                    x: moreButton.width - width
                    y: moreButton.height + 4
                    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
                    actions: [
                        { icon: "cam", text: qsTr("LNG_00081"), run: root.openCameraList },
                        { icon: "grid", text: qsTr("LNG_00783"), visible: root.canCreateView, run: root.createView },
                        { icon: "open", text: qsTr("LNG_00082"), run: root.openWebPage },
                        { icon: "swap", text: root.recorder.disablePtz ? qsTr("LNG_S0140") : qsTr("LNG_S0141"), run: root.togglePtz },
                        { icon: "up", text: qsTr("LNG_S0134"), visible: root.position > 0, run: function() { root.move(-1); } },
                        { icon: "open", text: qsTr("LNG_S0135"), visible: root.position < root.count - 1, run: function() { root.move(1); } },
                        { icon: "trash", text: qsTr("LNG_S0136"), danger: true, run: root.removeRequested }
                    ]
                }
            }
        }

        Flow {
            Layout.fillWidth: true
            spacing: 24

            Fact {
                icon: root.hasProblem ? "warn" : (root.signedIn ? "ok" : "info")
                text: root.hasProblem ? qsTr("LNG_S0115") : (root.signedIn ? qsTr("LNG_S0113") : qsTr("LNG_S0114"))
                color: root.hasProblem ? Theme.bad : (root.signedIn ? Theme.ok : Theme.muted)
            }
            Fact {
                icon: "cam"
                text: qsTr("LNG_S0118").arg(root.cameras.length)
            }
            Fact {
                visible: root.encrypted
                icon: "lock"
                text: qsTr("LNG_S0117")
            }
            Fact {
                visible: !!root.thumbnailProgress
                icon: "rec"
                text: root.thumbnailProgress ? qsTr("LNG_00646").arg(root.thumbnailProgress.completed).arg(root.thumbnailProgress.total).arg(root.thumbnailProgress.percent) : ""
            }
        }

        // What the recorder check found, in its own words.
        Repeater {
            model: root.hasProblem ? (root.status.errors || []) : []
            delegate: Text {
                text: (modelData.target ? modelData.target + ": " : "") + modelData.details
                color: Theme.ink
                font.pixelSize: Theme.textSize
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        GridLayout {
            visible: root.cameras.length > 0
            Layout.fillWidth: true
            columns: root.tileColumns
            columnSpacing: 4
            rowSpacing: 4

            Repeater {
                model: root.shownTiles

                delegate: Rectangle {
                    readonly property var camera: root.cameras[index]

                    Layout.preferredWidth: (root.width - 4 * (root.tileColumns - 1)) / root.tileColumns
                    Layout.preferredHeight: Layout.preferredWidth * 9 / 16
                    radius: 3
                    color: Theme.side

                    Text {
                        anchors.fill: parent
                        anchors.margins: 8
                        visible: picture.status !== Image.Ready
                        text: parent.camera ? (parent.camera.customName || parent.camera.name || parent.camera.channelId) : ""
                        color: Theme.muted
                        font.pixelSize: Theme.textSize
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    Image {
                        id: picture
                        anchors.fill: parent
                        fillMode: Image.PreserveAspectCrop
                        sourceSize.width: 320
                        cache: false
                        source: parent.camera ? "image://thumbnail/" + root.recorder.ip + "_" + parent.camera.channelId
                                                + "?v=" + (root.thumbnailProgress ? root.thumbnailProgress.completed : 0) : ""
                    }
                }
            }

            SettingsButton {
                visible: root.cameras.length > root.shownTiles
                text: qsTr("LNG_S0121").arg(root.cameras.length)
                Layout.fillWidth: true
                Layout.fillHeight: true
                onClicked: root.openCameraList()
            }
        }
    }
}

import QtQuick 2.12
import QtQuick.Layouts 1.12
import CCTV_Viewer.Core 1.0

// Settings -> General -> Graphics card: GPU or CPU decoding, what is in use, and the driver installer.
SettingsGroupBox {
    id: root

    readonly property bool ours: SystemInstaller.task === "gpu"
    property string activity: ""

    title: qsTr("LNG_S0020")

    onVisibleChanged: if (visible) VideoDecoding.check()
    Component.onCompleted: if (visible) VideoDecoding.check()

    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: root.visible
        onTriggered: root.activity = VideoDecoding.activity()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: [
                    { mode: "auto", label: qsTr("LNG_S0021") },
                    { mode: "cpu", label: qsTr("LNG_S0022") }
                ]
                delegate: SettingsButton {
                    Layout.fillWidth: true
                    text: modelData.label
                    selected: generalSettings.videoDecoding === modelData.mode
                    onClicked: {
                        generalSettings.videoDecoding = modelData.mode;
                        Context.writeSetting("", "videoDecoding", modelData.mode);
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            color: "#eeeeee"
            font.pixelSize: 12
            wrapMode: Text.WordWrap
            text: qsTr("LNG_S0023").arg(VideoDecoding.graphicsCards.length > 0 ? VideoDecoding.graphicsCards.join(", ") : qsTr("LNG_S0024"))
        }

        Text {
            Layout.fillWidth: true
            color: !VideoDecoding.checked ? "#8898a6" : (VideoDecoding.hardwareDecoder !== "" ? "#2ecc71" : "#f59e0b")
            font.pixelSize: 12
            wrapMode: Text.WordWrap
            text: !VideoDecoding.checked ? qsTr("LNG_S0025")
                : VideoDecoding.hardwareDecoder !== "" ? qsTr("LNG_S0026").arg(VideoDecoding.hardwareDecoder)
                : qsTr("LNG_S0027")
        }

        Text {
            Layout.fillWidth: true
            color: "#eeeeee"
            font.pixelSize: 12
            wrapMode: Text.WordWrap
            text: root.activity === "gpu" ? qsTr("LNG_S0028")
                : root.activity === "cpu" ? qsTr("LNG_S0029")
                : root.activity === "mixed" ? qsTr("LNG_S0030")
                : qsTr("LNG_S0031")
        }

        SettingsButton {
            visible: SystemInstaller.supported && VideoDecoding.checked && VideoDecoding.graphicsCards.length > 0
            enabled: !SystemInstaller.busy
            text: root.ours && SystemInstaller.busy ? qsTr("LNG_S0033") : qsTr("LNG_S0032")
            onClicked: SystemInstaller.installGpuDriver()
        }

        SettingsHint {
            visible: root.ours && (SystemInstaller.state === "done" || SystemInstaller.state === "failed")
            text: SystemInstaller.state === "done" ? qsTr("LNG_S0034") : qsTr("LNG_S0008")
        }

        ManualCommand {
            Layout.fillWidth: true
            visible: root.ours && SystemInstaller.state === "failed"
            text: SystemInstaller.manualCommand
        }

        SettingsHint {
            text: qsTr("LNG_S0035")
        }
    }
}

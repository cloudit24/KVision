import QtQuick 2.12
import QtQuick.Layouts 1.12
import CCTV_Viewer.Core 1.0

// Installs the driver that lets the graphics card decode video (Debian/Ubuntu package only).
ColumnLayout {
    id: root

    readonly property bool ours: SystemInstaller.task === "gpu"

    spacing: 8
    visible: SystemInstaller.supported && VideoDecoding.checked && VideoDecoding.graphicsCards.length > 0

    SettingsButton {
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
}

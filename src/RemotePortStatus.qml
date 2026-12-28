import QtQuick 2.12
import QtQuick.Layouts 1.12
import CCTV_Viewer.Core 1.0

// Says whether the firewall lets other devices reach the remote control page.
ColumnLayout {
    id: root

    readonly property bool ours: SystemInstaller.task === "remote-port"

    spacing: 8
    visible: hint.text !== ""

    SettingsHint {
        id: hint
        text: {
            if (!RemoteControl.running && !(root.ours && SystemInstaller.state !== "done")) return "";
            if (!SystemInstaller.supported) return qsTr("LNG_S0061");
            if (!root.ours) return "";
            if (SystemInstaller.busy) return qsTr("LNG_S0062");
            return SystemInstaller.state === "done" ? qsTr("LNG_S0063") : qsTr("LNG_S0064");
        }
    }

    ManualCommand {
        Layout.fillWidth: true
        visible: root.ours && (SystemInstaller.state === "failed" || SystemInstaller.state === "cancelled")
        text: SystemInstaller.manualCommand
    }
}

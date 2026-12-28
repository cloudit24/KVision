import QtQuick 2.12
import QtQuick.Layouts 1.12
import CCTV_Viewer.Core 1.0

// Checks for a new release, installs it and restarts KVision. Always visible in the settings sidebar.
ColumnLayout {
    id: root

    readonly property bool ours: SystemInstaller.task === "update"
    readonly property string installState: ours ? SystemInstaller.state : "idle"
    readonly property bool available: rootWindow.hasNewVersion

    spacing: 6

    SettingsButton {
        Layout.fillWidth: true
        accent: root.installState === "done" || root.available
        enabled: !SystemInstaller.busy && !rootWindow.isCheckingUpdates
        text: {
            if (root.installState === "downloading") return qsTr("LNG_S0003");
            if (root.installState === "installing") return qsTr("LNG_S0004");
            if (root.installState === "done") return qsTr("LNG_S0005");
            if (rootWindow.isCheckingUpdates) return qsTr("LNG_S0006");
            return root.available ? qsTr("LNG_S0002") : qsTr("LNG_S0001");
        }
        onClicked: {
            if (root.installState === "done") {
                rootWindow.performCleanRestart(false);
            } else if (!root.available) {
                rootWindow.checkForUpdates(true);
            } else if (SystemInstaller.supported) {
                SystemInstaller.installUpdate(rootWindow.newVersionString);
            } else {
                Qt.openUrlExternally(rootWindow.newVersionUrl);
            }
        }
    }

    SettingsHint {
        visible: text !== ""
        horizontalAlignment: Text.AlignHCenter
        text: {
            if (root.installState === "installing") return qsTr("LNG_S0007");
            if (root.installState === "failed") return qsTr("LNG_S0008");
            if (root.installState === "done") return "";
            if (root.available) return rootWindow.newVersionString;
            if (rootWindow.updateCheckStatus === "up_to_date") return qsTr("LNG_S0009");
            if (rootWindow.updateCheckStatus === "error") return qsTr("LNG_S0010");
            return "";
        }
    }

    ManualCommand {
        Layout.fillWidth: true
        visible: root.installState === "failed"
        text: SystemInstaller.manualCommand
    }
}

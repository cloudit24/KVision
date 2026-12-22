import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import CCTV_Viewer.Core 1.0

// Settings -> General -> Remote control: sign-in, port and on/off switch of the web page.
SettingsGroupBox {
    id: root

    readonly property int minimumPasswordLength: 8
    readonly property bool ours: SystemInstaller.task === "remote-port"
    readonly property bool hasStoredPassword: rootWindow.remoteSettings.passwordHash !== ""
                                              && usernameField.text === rootWindow.remoteSettings.username
                                              && passwordField.text === ""
    property bool startFailed: false

    title: qsTr("LNG_S0050")

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        SettingsHint {
            text: qsTr("LNG_S0051")
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: 12
            rowSpacing: 8

            Text { text: qsTr("LNG_S0052"); color: "#eeeeee"; font.pixelSize: 12 }
            SettingsField {
                Layout.fillWidth: true
                enabled: !RemoteControl.running
                id: usernameField
                text: rootWindow.remoteSettings.username
                maximumLength: 64
                validator: RegExpValidator { regExp: /[A-Za-z0-9._-]+/ }
            }

            Text { text: qsTr("LNG_S0053"); color: "#eeeeee"; font.pixelSize: 12 }
            SettingsField {
                Layout.fillWidth: true
                enabled: !RemoteControl.running
                id: passwordField
                echoMode: TextInput.Password
                maximumLength: 128
                placeholderText: root.hasStoredPassword ? qsTr("LNG_S0054") : qsTr("LNG_S0055").arg(root.minimumPasswordLength)
            }

            Text { text: qsTr("LNG_S0056"); color: "#eeeeee"; font.pixelSize: 12 }
            SettingsField {
                Layout.fillWidth: true
                enabled: !RemoteControl.running
                id: portField
                text: rootWindow.remoteSettings.port
                validator: IntValidator { bottom: 1024; top: 65535 }
            }
        }

        SettingsButton {
            text: RemoteControl.running ? qsTr("LNG_S0058") : qsTr("LNG_S0057")
            enabled: !SystemInstaller.busy
                     && (RemoteControl.running
                         || (usernameField.acceptableInput && portField.acceptableInput
                             && (root.hasStoredPassword || passwordField.text.length >= root.minimumPasswordLength)))
            onClicked: {
                if (RemoteControl.running) {
                    rootWindow.disableRemoteControl();
                } else {
                    root.startFailed = !rootWindow.enableRemoteControl(usernameField.text, passwordField.text, Number(portField.text));
                    if (!root.startFailed) {
                        passwordField.clear();
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            visible: root.startFailed && !RemoteControl.running
            color: "#f59e0b"
            font.pixelSize: 12
            wrapMode: Text.WordWrap
            text: qsTr("LNG_S0059")
        }

        TextEdit {
            Layout.fillWidth: true
            visible: RemoteControl.running
            readOnly: true
            selectByMouse: true
            color: "#2ecc71"
            font.pixelSize: 12
            wrapMode: Text.WordWrap
            text: qsTr("LNG_S0060").arg(RemoteControl.addresses.join("  "))
        }

        SettingsHint {
            visible: text !== ""
            text: {
                if (!RemoteControl.running && !(root.ours && SystemInstaller.state !== "done")) return "";
                if (!SystemInstaller.supported) return qsTr("LNG_S0061");
                if (!root.ours) return "";
                if (SystemInstaller.busy) return qsTr("LNG_S0062");
                if (SystemInstaller.state === "done") return qsTr("LNG_S0063");
                return qsTr("LNG_S0064");
            }
        }

        ManualCommand {
            Layout.fillWidth: true
            visible: root.ours && (SystemInstaller.state === "failed" || SystemInstaller.state === "cancelled")
            text: SystemInstaller.manualCommand
        }

        SettingsHint {
            text: qsTr("LNG_S0065")
        }
    }
}

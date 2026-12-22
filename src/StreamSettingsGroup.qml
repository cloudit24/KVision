import QtQuick 2.12
import QtQuick.Layouts 1.12

// Settings -> General -> Camera stream: main or sub stream for every camera at once.
SettingsGroupBox {
    title: qsTr("LNG_S0040")

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: [
                    { mode: "auto", label: qsTr("LNG_S0041") },
                    { mode: "main", label: qsTr("LNG_S0042") },
                    { mode: "sub", label: qsTr("LNG_S0043") }
                ]
                delegate: SettingsButton {
                    Layout.fillWidth: true
                    text: modelData.label
                    selected: generalSettings.liveStreamMode === modelData.mode
                    onClicked: rootWindow.setLiveStreamModeForAll(modelData.mode)
                }
            }
        }

        SettingsHint {
            text: qsTr("LNG_S0044")
        }

        SettingsHint {
            text: qsTr("LNG_S0045")
        }
    }
}

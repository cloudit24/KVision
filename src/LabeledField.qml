import QtQuick 2.12
import QtQuick.Layouts 1.12
import CCTV_Viewer.Themes 1.0

// Text field with its label above.
ColumnLayout {
    id: root

    property string label: ""
    property alias text: field.text
    property alias placeholderText: field.placeholderText
    property alias echoMode: field.echoMode
    property alias validator: field.validator

    function focusField() {
        field.forceActiveFocus();
    }

    spacing: 4
    Layout.fillWidth: true
    Layout.preferredWidth: 1

    Text {
        text: root.label
        color: Theme.ink
        font.pixelSize: Theme.textSize
        wrapMode: Text.WordWrap
        Layout.fillWidth: true
    }

    SettingsField {
        id: field
        Layout.fillWidth: true
        Accessible.name: root.label
    }
}

import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import CCTV_Viewer.Themes 1.0

// Label with a whole-number field below it. committed() fires for every valid number typed.
ColumnLayout {
    id: root

    property string label: ""
    property int value: 0
    property int minimum: 0
    property int maximum: 100
    signal committed(int number)

    spacing: 4
    opacity: enabled ? 1.0 : 0.5
    Layout.fillWidth: true

    onValueChanged: if (!field.activeFocus) field.text = value.toString()

    Label {
        text: root.label
        color: Theme.ink
        wrapMode: Text.WordWrap
        Layout.fillWidth: true
    }

    SettingsField {
        id: field
        Layout.preferredWidth: 80
        Layout.preferredHeight: 30
        Accessible.name: root.label
        maximumLength: root.maximum.toString().length
        validator: IntValidator { bottom: root.minimum; top: root.maximum }
        Component.onCompleted: text = root.value.toString()
        onTextEdited: if (acceptableInput) root.committed(parseInt(text, 10))
        onActiveFocusChanged: if (!activeFocus) text = root.value.toString()
    }
}

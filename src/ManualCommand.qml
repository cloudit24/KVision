import QtQuick 2.12

// Selectable terminal command, shown when the in-app installer could not do the job.
SettingsField {
    readOnly: true
    onActiveFocusChanged: if (activeFocus) selectAll()
}

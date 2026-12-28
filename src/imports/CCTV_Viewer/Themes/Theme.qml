pragma Singleton

import QtQuick 2.12
import CCTV_Viewer.Core 1.0

// The current look: colours (see ThemePalette) and the shared sizes.
ThemePalette {
    id: theme

    // Text and controls drawn over video stay light on dark in both themes.
    readonly property ThemePalette overlay: ThemePalette {}

    readonly property int textSize: 15
    readonly property int headingSize: 18
    readonly property int titleSize: 24
    readonly property int controlHeight: 36
    readonly property int radius: 6

    dark: String(Context.readSetting("", "theme", "dark")) !== "light"

    function setDark(value) {
        dark = value;
        Context.writeSetting("", "theme", value ? "dark" : "light");
    }
}

import QtQuick 2.12

// Every colour of the interface. The greys are neutral on purpose: the camera pictures are the only
// colourful thing on screen, and green, amber and red are kept for status.
QtObject {
    property bool dark: true

    readonly property color paper: dark ? "#1f1f1f" : "#f0f0f0" // window background
    readonly property color side: dark ? "#171717" : "#e3e3e3" // sidebar and live view bar
    readonly property color panel: dark ? "#2a2a2a" : "#fdfdfd" // raised groups, menus and dialogs
    readonly property color field: dark ? "#191919" : "#fdfdfd" // text fields
    readonly property color hover: dark ? "#383838" : "#d7d7d7" // hovered controls
    readonly property color line: dark ? "#404040" : "#d1d1d1" // separators and quiet borders
    readonly property color edge: dark ? "#747474" : "#7a7a7a" // control borders
    readonly property color ink: dark ? "#eeeeee" : "#1d1d1d" // text
    readonly property color muted: dark ? "#b4b4b4" : "#4d4d4d" // secondary text
    readonly property color accent: dark ? "#57c0e6" : "#005e8f" // selection and the main action; the blue of the K in the logo
    readonly property color accentHover: dark ? "#77d2f5" : "#004d7c"
    readonly property color accentInk: dark ? "#081822" : "#fcfcfc" // text on accent
    readonly property color select: dark ? "#203f4e" : "#b7daed" // background of the selected item
    readonly property color ok: dark ? "#6bd586" : "#09672e" // status: working
    readonly property color okTint: dark ? "#1f3423" : "#d6f0da"
    readonly property color bad: dark ? "#f98f87" : "#a92227" // status: failed, and destructive actions
    readonly property color badTint: dark ? "#462623" : "#ffe4e1"
    readonly property color warn: dark ? "#edbb64" : "#845000" // status: needs attention
    readonly property color warnTint: dark ? "#3a2e1b" : "#f8eace"

    function translucent(color, alpha) {
        return Qt.rgba(color.r, color.g, color.b, alpha);
    }

    // Colour as it has to be written inside an SVG "data:" address.
    function svg(color) {
        return "%23" + String(color).slice(-6);
    }
}

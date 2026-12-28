import QtQuick 2.12
import QtQuick.Controls 2.12
import CCTV_Viewer.Themes 1.0

// Window whose standard controls (menus, drop-downs, switches) follow the theme.
ApplicationWindow {
    color: Theme.paper

    palette {
        window: Theme.paper
        windowText: Theme.ink
        base: Theme.field
        alternateBase: Theme.panel
        text: Theme.ink
        button: Theme.panel
        buttonText: Theme.ink
        brightText: Theme.ink
        highlight: Theme.accent
        highlightedText: Theme.accentInk
        light: Theme.panel
        midlight: Theme.hover
        mid: Theme.line
        dark: Theme.edge
        shadow: "black"
        toolTipBase: Theme.panel
        toolTipText: Theme.ink
    }
}

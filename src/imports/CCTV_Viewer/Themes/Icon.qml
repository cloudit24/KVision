import QtQuick 2.12

// Line icon in one colour. Add new ones to "shapes" (24 x 24, stroke only).
Item {
    id: root

    property string name: ""
    property color color: Theme.ink
    property int size: 20

    readonly property var shapes: ({
        "rec": "<circle cx='12' cy='12' r='9'/><path d='M12 7v5l3.5 2'/>",
        "find": "<circle cx='11' cy='11' r='6.5'/><path d='m16 16 4.5 4.5'/>",
        "down": "<path d='M12 4v11m-5-4.5 5 5 5-5M4 20h16'/>",
        "stat": "<path d='M5 20v-7M12 20V5M19 20v-10'/>",
        "nvr": "<rect x='3' y='4' width='18' height='7' rx='1.5'/><rect x='3' y='13' width='18' height='7' rx='1.5'/><path d='M7 7.5h.01M7 16.500h.01'/>",
        "gear": "<path d='M4 7h9M17 7h3M4 17h3M11 17h9'/><circle cx='15' cy='7' r='2'/><circle cx='9' cy='17' r='2'/>",
        "more": "<path d='M5 12h.01M12 12h.01M19 12h.01' stroke-width='3'/>",
        "pin": "<path d='M9 4h6l-1 6 3 3H7l3-3zM12 13v7'/>",
        "full": "<path d='M4 9V4h5M15 4h5v5M20 15v5h-5M9 20H4v-5'/>",
        "min": "<path d='M5 18h14'/>",
        "x": "<path d='m6 6 12 12M18 6 6 18'/>",
        "grid": "<rect x='4' y='4' width='16' height='16' rx='1.5'/><path d='M12 4v16M4 12h16'/>",
        "group": "<path d='M3 7a2 2 0 0 1 2-2h4l2 2.500h8a2 2 0 0 1 2 2V17a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z'/>",
        "look": "<rect x='3' y='4' width='18' height='13' rx='1.5'/><path d='M8 21h8M12 17v4'/>",
        "swap": "<path d='M4 8h15l-3-3M20 16H5l3 3'/>",
        "news": "<path d='M6 3h9l4 4v14H6zM9 11h7M9 15h7'/>",
        "info": "<circle cx='12' cy='12' r='9'/><path d='M12 11v5M12 8h.01'/>",
        "back": "<path d='m14 6-6 6 6 6'/>",
        "open": "<path d='m6 9 6 6 6-6'/>",
        "up": "<path d='m6 15 6-6 6 6'/>",
        "ok": "<path d='m5 12.500 4.500 4.500L19 7.500'/>",
        "warn": "<path d='M12 4 2.500 20h19zM12 10v4.500M12 17.300h.01'/>",
        "lock": "<rect x='5' y='11' width='14' height='9' rx='1.5'/><path d='M8 11V8a4 4 0 0 1 8 0v3'/>",
        "cam": "<rect x='3' y='7' width='12' height='10' rx='1.5'/><path d='m15 11 6-3v8l-6-3'/>",
        "win": "<rect x='3' y='8' width='13' height='12' rx='1.5'/><path d='M8 8V4h13v12h-5'/>",
        "book": "<path d='M12 6c-2-1.5-5-2-8-2v14c3 0 6 .5 8 2 2-1.5 5-2 8-2V4c-3 0-6 .5-8 2zM12 6v14'/>",
        "unfull": "<path d='M9 4v5H4M20 9h-5V4M15 20v-5h5M4 15h5v5'/>",
        "gpu": "<rect x='6' y='6' width='12' height='12' rx='1.5'/><path d='M9 3v3M15 3v3M9 18v3M15 18v3M3 9h3M3 15h3M18 9h3M18 15h3'/>",
        "remote": "<rect x='7' y='3' width='10' height='18' rx='2'/><path d='M11 18h2'/>",
        "cell": "<rect x='4' y='4' width='16' height='16' rx='1.5'/><circle cx='12' cy='12' r='3'/>",
        "plus": "<path d='M12 5v14M5 12h14'/>",
        "trash": "<path d='M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13'/>"
    })

    implicitWidth: size
    implicitHeight: size

    Image {
        anchors.fill: parent
        sourceSize: Qt.size(root.size * 2, root.size * 2)
        source: root.shapes[root.name] === undefined ? ""
            : "data:image/svg+xml;utf8,<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' fill='none' stroke='"
              + Theme.svg(root.color) + "' stroke-width='1.7' stroke-linecap='round' stroke-linejoin='round'>" + root.shapes[root.name] + "</svg>"
    }
}

import QtQuick

// Settings' colours, measured from Windows 11 at 100% in both modes.
QtObject {
    property bool dark
    property color accent
    property string family
    property color wallpaper: "#808080"
    property real scale: 1    // Settings > Accessibility > Text size, 1 for 100%
    function px(size) { return Math.round(size * scale); }

    // Mica: the window takes some of the wallpaper's colour, as in File Explorer.
    function tint(grey, share) {
        const base = Qt.color(grey), w = wallpaper, light = 0.3 * w.r + 0.59 * w.g + 0.11 * w.b;
        const mix = (from, to) => Math.max(0, Math.min(1, from + (to - light) * share));
        return Qt.rgba(mix(base.r, w.r), mix(base.g, w.g), mix(base.b, w.b), 1);
    }

    readonly property color window: tint(dark ? "#1c1c1c" : "#f3f3f3", dark ? 0.25 : 0.1)
    readonly property color card: dark ? "#0dffffff" : "#b3ffffff"
    readonly property color cardHover: dark ? "#15ffffff" : "#80f9f9f9"
    readonly property color cardPress: dark ? "#08ffffff" : "#4df9f9f9"
    readonly property color cardEdge: dark ? "#1a000000" : "#0f000000"
    readonly property color navHover: dark ? "#0affffff" : "#06000000"
    readonly property color navChosen: dark ? "#0fffffff" : "#0a000000"
    readonly property color text: dark ? "#ffffff" : "#1a1a1a"
    readonly property color soft: dark ? "#c5c5c5" : "#5f5f5f"
    readonly property color off: dark ? "#787878" : "#a0a0a0"
    readonly property color field: dark ? "#0fffffff" : "#f2ffffff"
    readonly property color fieldEdge: dark ? "#1affffff" : "#0f000000"
    readonly property color fieldInUse: dark ? "#1f1f1f" : "#ffffff"
    readonly property color hover: dark ? "#0fffffff" : "#0a000000"
    readonly property color menu: dark ? "#2c2c2c" : "#f9f9f9"
    readonly property color menuEdge: dark ? "#3d3d3d" : "#e0e0e0"
    readonly property color edge: dark ? "#3a3a3a" : "#b3b3b3"
    // Link text and the switch's "on" colour: lighter in dark mode, as Windows does.
    readonly property color link: dark ? Qt.lighter(accent, 1.6) : Qt.darker(accent, 1.16)
}

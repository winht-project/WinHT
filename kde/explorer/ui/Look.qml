import QtQuick

// File Explorer's colours, measured from Windows 11 screenshots in both themes.
QtObject {
    property bool dark
    property color accent
    property string family
    property color wallpaper: "#808080"
    property real scale: 1    // Settings > Accessibility > Text size, 1 for 100%
    function px(size) { return Math.round(size * scale); }

    // Windows gives the title bar the wallpaper's colour while the window is in
    // use: the same brightness, moved part of the way to the wallpaper's hue.
    function tint(grey, share) {
        const base = Qt.color(grey), w = wallpaper, light = 0.3 * w.r + 0.59 * w.g + 0.11 * w.b;
        const mix = (from, to) => Math.max(0, Math.min(1, from + (to - light) * share));
        return Qt.rgba(mix(base.r, w.r), mix(base.g, w.g), mix(base.b, w.b), 1);
    }

    readonly property color strip: tint(dark ? "#0a0a0a" : "#dadada", dark ? 0.37 : 0.2)
    readonly property color bar: tint(dark ? "#1f1f1f" : "#f4f4f4", dark ? 0.2 : 0.1)
    readonly property color field: tint(dark ? "#2c2c2c" : "#fcfcfc", dark ? 0.2 : 0.05)
    readonly property color fieldInUse: dark ? "#1f1f1f" : "#ffffff"
    readonly property color line: dark ? "#3a3a3a" : "#c9c9c9"
    readonly property color edge: dark ? "#3a3a3a" : "#b3b3b3"
    readonly property color page: dark ? "#191919" : "#ffffff"
    readonly property color sideEdge: dark ? "#202020" : "#f7f7f7"
    readonly property color status: dark ? "#1c1c1c" : "#ffffff"
    readonly property color divider: dark ? "#333333" : "#e5e5e5"
    readonly property color text: dark ? "#ffffff" : "#1a1a1a"
    readonly property color soft: dark ? "#c5c5c5" : "#5f5f5f"
    readonly property color header: dark ? "#dedede" : "#4c607a"
    readonly property color off: dark ? "#6f6f6f" : "#a0a0a0"
    readonly property color hover: dark ? "#0fffffff" : "#0a000000"
    readonly property color press: dark ? "#0affffff" : "#06000000"
    readonly property color side: dark ? "#333333" : "#d9d9d9"
    readonly property color sideLine: dark ? "#333333" : "#949494"
    readonly property color row: dark ? "#2b2b2b" : "#e5f3ff"
    readonly property color chosen: dark ? "#505050" : "#cce8ff"
    readonly property color chosenEdge: dark ? "#c3c3c3" : "#000000"
    readonly property color idle: dark ? "#333333" : "#d9d9d9"
    readonly property color menu: dark ? "#2c2c2c" : "#f9f9f9"
    readonly property color menuEdge: dark ? "#3d3d3d" : "#c8c8c8"
    readonly property color track: dark ? "#e6e6e6" : "#e6e6e6"
}

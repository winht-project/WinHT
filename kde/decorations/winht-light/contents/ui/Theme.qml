// Made by tools/make-kde-theme.py from WinHT's CSS. Do not edit.
import QtQuick

QtObject {
    readonly property color border: "#666e6e6e"
    readonly property color titlebar: "#fff3f3f3"
    readonly property color title: "#ff000000"
    readonly property color titleInactive: "#ff919191"
    readonly property color captionGlyph: "#ff000000"
    readonly property color captionHover: "#0a000000"
    readonly property color captionPressed: "#07000000"
    readonly property color closeHover: "#ffbc2713"
    readonly property color closePressed: "#ffa3301f"
    readonly property color closeGlyphColor: "#ffffffff"
    readonly property color disabled: "#5c000000"
    readonly property int radius: 8
    readonly property int borderWidth: 1
    readonly property int titlebarHeight: 30
    readonly property int itemTop: 6
    readonly property int iconLeft: 8
    readonly property int iconGap: 5
    readonly property int captionButtonWidth: 46
    readonly property int resizeEdge: 6
    readonly property int shadowLeft: 48
    readonly property int shadowTop: 36
    readonly property int shadowBottom: 60
    readonly property int shadowInset: 48
    readonly property real mica: 0.1
    readonly property string minimizeGlyph: '<path d="M0 4.5h10"/>'
    readonly property string maximizeGlyph: '<rect x=".5" y=".5" width="9" height="9" rx=".35"/>'
    readonly property string restoreGlyph: '<rect x=".5" y="2.5" width="7" height="7" rx=".35"/><path d="M2.5.5h6.65a.35.35 0 0 1 .35.35V7.5"/>'
    readonly property string closeGlyph: '<path d="M.25.25l9.5 9.5M9.75.25l-9.5 9.5"/>'

    function glyphSource(glyph, colour) {
        const rgb = Qt.rgba(colour.r, colour.g, colour.b, 1).toString();
        return "data:image/svg+xml;utf8," + encodeURIComponent(
            '<svg xmlns="http://www.w3.org/2000/svg" width="10" height="10" viewBox="0 0 10 10" fill="none" stroke="'
            + rgb + '" stroke-opacity="' + colour.a + '">' + glyph + '</svg>');
    }
}

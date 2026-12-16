import QtQuick
import QtQuick.Window

// A line icon from explorer.py, sharp at every display scale.
Image {
    id: glyph
    property string name
    property color colour: app.look.text
    property color accent: app.look.accent
    property int side: 16
    function plain(colour) { return String(colour).slice(-6); }
    width: side; height: side
    sourceSize: Qt.size(Math.round(side * Screen.devicePixelRatio), Math.round(side * Screen.devicePixelRatio))
    source: name ? `image://glyph/${name}/${plain(colour)}/${plain(accent)}` : ""
    opacity: enabled ? 1 : 0.4
}

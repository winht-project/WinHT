import QtQuick
import QtQuick.Window

// An icon from the desktop's theme.
Image {
    property string name
    property int side: 16
    width: side; height: side
    sourceSize: Qt.size(Math.round(side * Screen.devicePixelRatio), Math.round(side * Screen.devicePixelRatio))
    source: name ? `image://icon/${name}?${app.look.dark}` : ""
}

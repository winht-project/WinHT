import QtQuick
import QtQuick.Window

// White line icons, sharp at every display scale.
Image {
    property string name
    property int side: 16
    width: side; height: side
    sourceSize: Qt.size(Math.round(side * Screen.devicePixelRatio), Math.round(side * Screen.devicePixelRatio))
    source: name ? Qt.resolvedUrl("icons/" + name + ".svg") : ""
}

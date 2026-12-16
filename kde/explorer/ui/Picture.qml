import QtQuick
import QtQuick.Window

// An icon from the desktop's theme, or a small version of a picture file.
Item {
    id: picture
    property string name
    property string file
    property int side: 16
    width: side; height: side
    Image {
        anchors.fill: parent
        visible: thumbnail.status !== Image.Ready
        sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
        source: picture.name ? `image://icon/${picture.name}?${app.look.dark}` : ""
    }
    Image {
        id: thumbnail
        anchors.fill: parent
        asynchronous: true
        fillMode: Image.PreserveAspectFit
        sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), 0)
        source: picture.file ? encodeURI("file://" + picture.file).replace(/#/g, "%23").replace(/\?/g, "%3F") : ""
    }
}

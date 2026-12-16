import QtQuick
import QtQuick.Effects

// A person's picture cut to a circle, or the outline of a person.
Item {
    id: avatar
    property string picture
    // SDDM gives its own stock face to people without a picture. Show the
    // outline in its place, as the lock screen does.
    readonly property bool stock: /\/sddm\/faces\/(\.|default\.)face\.icon$/.test(picture)
    readonly property bool ready: image.status === Image.Ready
    Rectangle { anchors.fill: parent; radius: width / 2; color: "#10ffffff"; visible: !avatar.ready }
    Glyph {
        anchors.fill: parent
        visible: !avatar.ready
        side: avatar.width
        name: "user"
    }
    Image {
        id: image
        anchors.fill: parent
        visible: false
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(384, 384)
        source: avatar.picture && !avatar.stock ? (avatar.picture.startsWith("file:") ? avatar.picture : "file://" + avatar.picture.split("/").map(encodeURIComponent).join("/")) : ""
    }
    Rectangle { id: round; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
    MultiEffect { anchors.fill: parent; visible: avatar.ready; source: image; maskEnabled: true; maskSource: round; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
}

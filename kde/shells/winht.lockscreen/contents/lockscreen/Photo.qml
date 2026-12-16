import QtQuick
import QtQuick.Effects

// The person's own picture, cut to a circle.
Item {
    readonly property alias status: image.status
    Image {
        id: image
        anchors.fill: parent
        visible: false
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(384, 384)
        source: kscreenlocker_userImage ? "file://" + kscreenlocker_userImage.split("/").map(encodeURIComponent).join("/") : ""
    }
    Rectangle { id: round; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
    MultiEffect { anchors.fill: parent; visible: image.status === Image.Ready; source: image; maskEnabled: true; maskSource: round; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
}

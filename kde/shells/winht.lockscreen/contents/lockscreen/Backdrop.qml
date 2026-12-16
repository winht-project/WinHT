import QtQuick
import QtCore

// The wallpaper, which is blurred behind the sign-in screen. That is the one
// chosen in System Settings > Screen Locking, or the desktop's if none is.
Item {
    id: backdrop
    property bool blurred: false
    readonly property bool chosen: !desktop.wanted || own.status !== Image.Ready

    // Only read, never written. Whether the person chose a picture: `wallpaper`
    // doesn't tell that from the default, which some systems set. Qt sees KDE's
    // [Greeter][Wallpaper][org.kde.image][General] as [Greeter].
    Settings {
        id: theirs
        location: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/kscreenlockerrc"
    }
    Component.onCompleted: desktop.wanted = typeof wallpaper !== "undefined" && wallpaper?.pluginName === "org.kde.image" && !theirs.value("Greeter/Image")

    Loader {
        id: desktop
        property bool wanted: false
        active: wanted
        source: "DesktopPicture.qml"
    }
    Image {
        id: own
        anchors.fill: parent
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
        source: desktop.item?.picture ?? ""
        visible: !backdrop.chosen
    }
    Loader {
        id: blur
        anchors.fill: parent
        // Not with software rendering, which can't blur.
        active: GraphicsInfo.api !== GraphicsInfo.Software
        source: "Blur.qml"
        opacity: backdrop.blurred ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 250 } }
        Binding { target: blur.item; property: "picture"; value: backdrop.chosen ? (typeof wallpaper === "undefined" ? null : wallpaper) : own; when: blur.item !== null }
    }
    // Keeps white text easy to read on any picture.
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: backdrop.blurred ? 0.12 : 0.04
        Behavior on opacity { NumberAnimation { duration: 250 } }
    }
}

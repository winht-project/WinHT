import QtQuick
import QtQuick.Dialogs

// Personalization > Background: the desktop's pictures, or one of your own.
Page {
    id: background
    readonly property var pictures: app.settings.background.wallpapers

    Card {
        glyph: "picture"; title: "Choose a photo"; detail: "Pictures that came with your desktop"; kind: "control"
        height: 68 + Math.ceil(pictures.length / grid.columns) * 106 + 8
    }
    // Drawn over the card above, as its lower part.
    Item {
        width: parent.width; height: 1
        Grid {
            id: grid
            x: 59; y: -(Math.ceil(background.pictures.length / columns) * 106 + 8)
            columns: Math.max(1, Math.floor((background.width - 20 - 59 - 20) / 166))
            spacing: 8
            Repeater {
                model: background.pictures
                Rectangle {
                    id: tile
                    required property var modelData
                    width: 158; height: 98; radius: 6
                    color: "transparent"
                    border.width: tileMouse.containsMouse ? 2 : 0
                    border.color: app.look.link
                    Image {
                        anchors.fill: parent; anchors.margins: 3
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize: Qt.size(320, 200)
                        source: "file://" + encodeURI(tile.modelData.thumb)
                    }
                    MouseArea { id: tileMouse; anchors.fill: parent; hoverEnabled: true; onClicked: app.settings.background.setWallpaper(tile.modelData.path) }
                }
            }
        }
    }
    Card {
        glyph: "folder-line"; title: "Choose a photo of your own"; kind: "control"
        WinButton { y: 18; width: 130; text: "Browse photos"; onClicked: browse.open() }
    }
    Card {
        glyph: "display"; title: "More background options"; detail: "Slideshow, solid color, how the picture fits"; kind: "out"
        onClicked: app.settings.openKde("kcm_wallpaper")
    }
    FileDialog {
        id: browse
        title: "Choose a picture"
        nameFilters: ["Pictures (*.png *.jpg *.jpeg *.webp *.bmp)"]
        onAccepted: app.settings.background.setWallpaper(String(selectedFile))
    }
}

import QtQuick

// The top of Home and System: this computer's picture and name, then its network
// (on Home) and updates.
Item {
    id: header
    property bool network: false
    readonly property var info: app.settings.device.info
    width: parent ? parent.width : 0; height: 108

    Rectangle {
        y: 12; width: 120; height: 68; radius: 4
        color: app.look.wallpaper
        border.color: app.look.dark ? "#000000" : "#1a1a1a"; border.width: 3
        clip: true
        Image {
            anchors.fill: parent; anchors.margins: 3
            visible: !!app.settings.background.current
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize: Qt.size(240, 136)
            source: app.settings.background.current ? "file://" + encodeURI(app.settings.background.current) : ""
        }
    }
    Column {
        x: 136; y: 46 - height / 2
        Words { text: app.settings.about.name; font.pixelSize: app.look.px(20); font.weight: Font.DemiBold }
        Words { text: app.settings.about.info.model || app.settings.computerModel }
        Words {
            text: "Rename"; color: app.look.link
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: app.renamePc() }
        }
    }
    Row {
        x: parent.width - width; y: 22
        spacing: 24
        Item {
            visible: header.network
            width: 36 + Math.max(netName.implicitWidth, 70); height: 40
            Glyph { y: 4; side: 20; name: header.info.wifi ? "wifi" : "ethernet"; colour: app.look.link }
            Column {
                x: 36
                Words { id: netName; text: header.info.network || "Network"; font.weight: Font.DemiBold }
                Words { text: header.info.networkState ?? ""; font.pixelSize: app.look.px(12); color: app.look.soft }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: app.go("network") }
        }
        Item {
            width: 36 + updatesWords.width; height: 40
            Glyph { y: 4; side: 20; name: "refresh"; colour: app.look.link }
            Column {
                id: updatesWords
                x: 36
                Words { text: "Updates"; font.weight: Font.DemiBold }
                Words { text: "Check for updates"; font.pixelSize: app.look.px(12); color: app.look.soft }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: app.go("updates") }
        }
    }
}

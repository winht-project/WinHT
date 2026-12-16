import QtQuick

// This PC: every drive, and how full it is.
Item {
    id: page
    property var drives: app.explorer.drives()
    property string chosen
    Connections { target: app.tab; function onMoved() { page.drives = app.explorer.drives(); } }
    Connections { target: app.explorer; function onPlacesChanged() { page.drives = app.explorer.drives(); } }
    MouseArea { anchors.fill: parent; onClicked: page.chosen = "" }
    Glyph { x: 6; y: 13; side: 13; name: "chevron-down"; colour: app.look.soft }
    Words { x: 22; y: 6; height: 26; text: "Devices and drives"; font.pixelSize: app.look.px(15); color: app.look.dark ? app.look.text : "#003399" }
    Flow {
        x: 18; y: 34; width: parent.width - 26; spacing: 4
        Repeater {
            model: page.drives
            Rectangle {
                id: drive
                required property var modelData
                readonly property bool here: page.chosen === modelData.path
                width: 250; height: 52
                color: here ? app.look.chosen : mouse.containsMouse || drop.over ? app.look.row : "transparent"
                border.width: here ? 1 : 0
                border.color: app.look.chosenEdge
                Picture { x: 2; y: 4; side: 46; name: drive.modelData.icon }
                Words { x: 53; y: 2; width: 190; text: drive.modelData.name }
                Rectangle {
                    x: 53; y: 19; width: 189; height: 13
                    color: app.look.track
                    border.color: "#bcbcbc"
                    Rectangle {
                        x: 1; y: 1; height: 11
                        width: 187 * drive.modelData.used
                        color: drive.modelData.used > 0.9 ? "#da2626" : app.look.dark ? "#0a78d4" : app.look.accent
                    }
                }
                Words { x: 53; y: 34; width: 190; text: drive.modelData.space; color: app.look.soft }
                DropSpot { id: drop; anchors.fill: parent; target: drive.modelData.path }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: page.chosen = drive.modelData.path
                    onDoubleClicked: app.tab.go(drive.modelData.path)
                }
            }
        }
    }
}

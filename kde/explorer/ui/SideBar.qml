import QtQuick

// Home, the pinned folders, and This PC with its drives.
Flickable {
    id: side
    contentHeight: column.height + 8
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    readonly property var rows: [{name: "Home", place: "home", icon: "user-home"}, {line: true}]
        .concat(app.explorer.pinned.map(each => Object.assign({pinned: true}, each)))
        .concat([{line: true}, {name: "This PC", place: "pc", icon: "computer"}])
        .concat(app.explorer.disks.map(each => Object.assign({inner: true}, each)))
    Column {
        id: column
        y: 4
        Repeater {
            model: side.rows
            Item {
                id: entry
                required property var modelData
                readonly property bool here: modelData.place === app.tab.location
                width: side.width
                height: modelData.line ? 24 : 24
                Rectangle { visible: !!entry.modelData.line; x: 11; y: 12; width: parent.width - 22; height: 1; color: app.look.line }
                Rectangle {
                    visible: !entry.modelData.line
                    x: 3; width: parent.width - 6; height: 24
                    color: entry.here ? app.look.side : mouse.containsMouse || drop.over ? app.look.row : "transparent"
                    border.width: entry.here && !app.look.dark ? 1 : 0
                    border.color: app.look.sideLine
                    Picture { x: entry.modelData.inner ? 32 : 24; y: 4; name: entry.modelData.icon ?? "" }
                    Words { x: entry.modelData.inner ? 53 : 45; width: (pin.visible ? pin.x : parent.width) - x - 2; height: 24; text: entry.modelData.name ?? "" }
                    Glyph { id: pin; visible: !!entry.modelData.pinned; x: parent.width - 16; y: 6; side: 12; name: "pin"; colour: app.look.dark ? "#a0a0a0" : "#8a8f94" }
                    DropSpot { id: drop; anchors.fill: parent; target: entry.modelData.place ?? "" }
                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        onClicked: mouse => mouse.button === Qt.MiddleButton ? app.explorer.newTab(entry.modelData.place) : app.tab.go(entry.modelData.place)
                    }
                }
            }
        }
    }
}

import QtQuick

// A folder or file on the Home page.
Rectangle {
    id: row
    required property var modelData
    property Item home
    property bool folder: false
    readonly property bool chosen: home.chosen === modelData.path
    x: 81; width: Math.min(parent.width - 100, 800); height: 34
    radius: 4
    color: chosen ? (app.active && app.filesFocused ? app.look.chosen : app.look.idle) : mouse.containsMouse || drop.over ? app.look.row : "transparent"
    border.width: chosen && app.active && app.filesFocused ? 1 : 0
    border.color: app.look.chosenEdge
    Picture { x: 10; y: 5; side: 24; name: row.modelData.icon; file: row.modelData.picture ? row.modelData.path : "" }
    Words { x: 46; width: 255; height: 34; text: row.modelData.name; font.pixelSize: app.look.px(13) }
    Words { x: 317; width: 170; height: 34; text: row.modelData.date; color: row.chosen ? app.look.text : app.look.soft }
    Words { x: 498; width: 180; height: 34; text: row.modelData.place ?? ""; color: row.chosen ? app.look.text : app.look.soft }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: mouse => {
            app.focusFiles();
            row.home.chosen = row.modelData.path;
            if (mouse.button !== Qt.RightButton) return;
            app.clicked = mapToItem(null, mouse.x, mouse.y);
            app.openMenu(app.commands.placeMenu(row.modelData.path), 267, false);
        }
        onClicked: mouse => { if (app.explorer.options.single_click && mouse.button === Qt.LeftButton) app.tab.open(row.modelData.path); }
        onDoubleClicked: mouse => { if (!app.explorer.options.single_click && mouse.button === Qt.LeftButton) app.tab.open(row.modelData.path); }
    }
    DropSpot { id: drop; anchors.fill: parent; enabled: row.folder; target: row.modelData.path }
}

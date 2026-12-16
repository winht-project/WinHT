import QtQuick

// Quick access and recent files.
Flickable {
    id: page
    contentHeight: column.height + 16
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    property string chosen
    property var folders: app.explorer.quickAccess()
    property var files: app.explorer.recent()
    Connections { target: app.tab; function onMoved() { page.folders = app.explorer.quickAccess(); page.files = app.explorer.recent(); } }
    ScrollLine { target: page }
    // Clicking beside the rows selects nothing.
    MouseArea { width: page.width; height: Math.max(page.height, page.contentHeight); onPressed: { app.focusFiles(); page.chosen = ""; } }
    Keys.onPressed: event => {
        const rows = (quick.open ? folders : []).concat(recent.open ? files : []), at = rows.findIndex(each => each.path === chosen);
        const last = rows.length - 1;
        const to = {[Qt.Key_Down]: at + 1, [Qt.Key_Up]: at < 0 ? last : at - 1, [Qt.Key_Home]: 0, [Qt.Key_End]: last}[event.key];
        if (to !== undefined && last >= 0) {
            chosen = rows[Math.max(0, Math.min(last, to))].path;
            const row = [...column.children].find(each => each.chosen);
            if (row) contentY = Math.max(0, Math.min(Math.max(contentY, row.y + row.height - height), row.y, Math.max(0, contentHeight - height)));
        } else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !event.modifiers && at >= 0) app.tab.open(chosen);
        else return;
        event.accepted = true;
    }
    Column {
        id: column
        width: page.width
        Section { id: quick; title: "Quick access" }
        Repeater { model: quick.open ? page.folders : []; PageRow { home: page; folder: true } }
        Item { width: 1; height: 14 }
        Item {
            width: parent.width; height: 34
            Glyph { x: 24; y: 11; side: 13; name: recent.open ? "chevron-down" : "chevron-right" }
            Rectangle {
                id: recent
                property bool open: true
                x: 55; y: 2; width: 90; height: 31; radius: 15.5
                color: app.look.accent
                readonly property color ink: app.look.dark ? "#000000" : "#ffffff"
                Glyph { x: 11; y: 7; name: "clock"; colour: recent.ink }
                Words { x: 36; height: parent.height; text: "Recent"; color: recent.ink; font.pixelSize: app.look.px(14) }
            }
            MouseArea { width: 150; height: parent.height; onClicked: recent.open = !recent.open }
        }
        Item {
            visible: recent.open && page.files.length > 0
            width: parent.width; height: 46
            Repeater {
                model: [[86, "Name"], [398, "Date accessed"], [579, "File location"]]
                Words { required property var modelData; x: modelData[0]; y: 8; text: modelData[1]; font.pixelSize: app.look.px(13) }
            }
        }
        Repeater { model: recent.open ? page.files : []; PageRow { home: page } }
        Words {
            visible: recent.open && !page.files.length
            x: 86; height: 60
            text: "After you've opened some files, the most recent ones show here."
            color: app.look.soft; font.pixelSize: app.look.px(13)
        }
    }
}

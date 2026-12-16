import QtQuick
import QtQuick.Controls.Basic

// A page's rows, scrolling under its title.
Flickable {
    id: page
    default property alias rows: column.data
    contentHeight: column.height + 24
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    Column {
        id: column
        width: page.width - 20
        spacing: 4
    }
    ScrollBar.vertical: ScrollBar {
        visible: page.contentHeight > page.height
        width: 14; padding: 4
        contentItem: Rectangle {
            implicitWidth: 2
            x: parent.width - width - 4
            width: parent.hovered || parent.pressed ? 6 : 2
            radius: 3
            color: app.look.dark ? "#9f9f9f" : "#868686"
        }
    }
}

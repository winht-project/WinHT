import QtQuick

// One of Home's big cards: a heading, a line under it, then its rows.
Rectangle {
    id: panel
    property string title
    property string detail
    default property alias rows: list.data
    width: parent ? parent.width : 0
    height: list.y + list.height
    radius: 8
    color: app.look.card
    border.color: app.look.cardEdge

    Words { x: 24; y: 26; height: 28; text: panel.title; font.pixelSize: app.look.px(20); font.weight: Font.DemiBold }
    Words { visible: !!panel.detail; x: 24; y: 62; height: 20; text: panel.detail; color: app.look.soft }
    Column {
        id: list
        y: panel.detail ? 106 : 72
        width: parent.width
    }
}

import QtQuick

// Windows 11's expander: a row like a Card that opens to show more under it,
// with room for a button (such as Copy) before its chevron.
Rectangle {
    id: box
    property string glyph
    property string title
    property string detail
    property bool open: true
    default property alias rows: body.data
    property alias control: holder.data
    width: parent ? parent.width : 0
    height: header.height + (open ? body.height + 1 : 0)
    radius: 4
    clip: true
    color: app.look.card
    border.color: app.look.cardEdge
    Accessible.role: Accessible.Grouping
    Accessible.name: title

    Rectangle {
        id: header
        width: parent.width; height: Math.max(68, words.height + 30)
        radius: 4
        color: mouse.pressed ? app.look.cardPress : mouse.containsMouse ? app.look.cardHover : "transparent"
        MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: box.open = !box.open }
        Glyph { x: 19; y: (parent.height - height) / 2; side: 20; name: box.glyph }
        Column {
            id: words
            x: 59; y: (header.height - height) / 2; width: holder.x - x - 12
            Words { width: parent.width; text: box.title }
            Words { visible: !!box.detail; width: parent.width; text: box.detail; font.pixelSize: app.look.px(12); color: app.look.soft }
        }
        Item { id: holder; x: parent.width - width - 56; width: childrenRect.width; height: parent.height }
        Rectangle {
            x: parent.width - 44; y: (parent.height - 32) / 2; width: 32; height: 32; radius: 4
            color: chevronMouse.pressed ? app.look.cardPress : chevronMouse.containsMouse ? app.look.hover : "transparent"
            Glyph { anchors.centerIn: parent; side: 12; name: box.open ? "chevron-up" : "chevron-down" }
            MouseArea { id: chevronMouse; anchors.fill: parent; hoverEnabled: true; onClicked: box.open = !box.open }
        }
    }
    Rectangle { y: header.height; width: parent.width; height: 1; color: app.look.cardEdge; visible: box.open }
    Column {
        id: body
        y: header.height + 1
        width: parent.width
        visible: box.open
        topPadding: 10; bottomPadding: 14
    }
}

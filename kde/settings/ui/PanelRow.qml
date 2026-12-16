import QtQuick

// A row inside a Panel: a line above, an icon, a name, then a chevron or a control.
Rectangle {
    id: row
    property string glyph
    property string title
    property string value
    property bool opens: true
    default property alias control: holder.data
    signal clicked()
    width: parent ? parent.width : 0
    height: 69
    color: opens && mouse.pressed ? app.look.cardPress : opens && mouse.containsMouse ? app.look.cardHover : "transparent"
    Accessible.role: opens ? Accessible.Button : Accessible.Pane
    Accessible.name: title

    Rectangle { width: parent.width; height: 1; color: app.look.cardEdge }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: row.opens; enabled: row.opens; onClicked: row.clicked() }
    Glyph { visible: !!row.glyph; x: 26; y: 26; side: 18; name: row.glyph }
    Words { x: row.glyph ? 66 : 24; height: parent.height; width: parent.width - x - 120; text: row.title }
    Words { visible: !!row.value; x: holder.x - width - 12; height: parent.height; text: row.value; color: app.look.soft }
    Item { id: holder; x: parent.width - width - (row.opens ? 46 : 24); width: childrenRect.width; height: parent.height }
    Glyph { visible: row.opens; x: parent.width - 34; y: 26; name: "chevron-right" }
}

import QtQuick

// One kind of file on Storage: its icon, name, size, and a bar for its share of the disk.
Rectangle {
    id: row
    property string glyph
    property string title
    property string size
    property real share
    property bool opens: true
    signal clicked()
    width: parent ? parent.width : 0
    height: 68; radius: 4
    color: opens && mouse.pressed ? app.look.cardPress : opens && mouse.containsMouse ? app.look.cardHover : app.look.card
    border.color: app.look.cardEdge
    Accessible.role: opens ? Accessible.Button : Accessible.Pane
    Accessible.name: title + ", " + size

    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: row.opens; enabled: row.opens; onClicked: row.clicked() }
    Glyph { x: 19; y: 24; side: 20; name: row.glyph }
    Words { x: 59; y: 14; height: 20; width: sizeWords.x - x - 12; text: row.title }
    Words { id: sizeWords; x: parent.width - width - 46; y: 14; height: 20; text: row.size }
    UsageBar { x: 59; y: 42; width: parent.width - x - 46; share: row.share; warn: false }
    Glyph { visible: row.opens; x: parent.width - 33; y: 26; side: 16; name: "chevron-right" }
}

import QtQuick

// One row of a page: an icon, a name and a line about it, then a chevron (it opens
// a page), an arrow out (it opens KDE's page), or a control such as a switch.
Rectangle {
    id: card
    property string glyph
    property string title
    property string detail
    property string kind: "page"        // "page", "out", or "control"
    default property alias control: holder.data
    signal clicked()
    readonly property bool opens: kind !== "control"

    width: parent ? parent.width : 0
    // The row's own part: 68px at 100%, taller when Text size makes its words bigger.
    readonly property int rowHeight: Math.max(68, words.height + 30)
    height: rowHeight
    radius: 4
    color: opens && mouse.pressed ? app.look.cardPress : opens && mouse.containsMouse ? app.look.cardHover : app.look.card
    border.color: app.look.cardEdge
    Accessible.role: opens ? Accessible.Button : Accessible.Pane
    Accessible.name: title

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: card.opens
        enabled: card.opens
        onClicked: card.clicked()
    }
    Glyph { x: 19; y: (card.rowHeight - height) / 2; side: 20; name: card.glyph }
    Column {
        id: words
        x: 59; y: (card.rowHeight - height) / 2; width: holder.x - x - 12
        Words { width: parent.width; text: card.title }
        Words {
            visible: !!card.detail
            width: parent.width
            text: card.detail
            font.pixelSize: app.look.px(12)
            color: app.look.soft
        }
    }
    Item {
        id: holder
        x: parent.width - width - (card.opens ? 46 : 20)
        width: childrenRect.width; height: card.rowHeight
    }
    Glyph {
        visible: card.opens
        x: parent.width - 33; y: (card.rowHeight - height) / 2
        name: card.kind === "out" ? "open-out" : "chevron-right"
        side: card.kind === "out" ? 14 : 16
    }
}

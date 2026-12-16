import QtQuick
import QtQuick.Controls.Basic

// Windows 11's drop-down box: the choice, a chevron, and a list that opens over it.
// A long list, such as time zones, scrolls and opens below the box.
Item {
    id: choice
    property var options: []      // [[value, label], ...]
    property var value
    signal picked(var value)
    readonly property int current: Math.max(0, options.findIndex(each => each[0] === value))
    readonly property bool long: options.length > 10
    width: 200; height: parent ? parent.height : 32

    Rectangle {
        id: box
        y: (parent.height - height) / 2
        width: parent.width; height: 32; radius: 4
        color: mouse.pressed ? app.look.cardPress : mouse.containsMouse ? app.look.cardHover : app.look.field
        border.color: app.look.fieldEdge
        Words { x: 11; height: parent.height; width: parent.width - 44; text: choice.options[choice.current]?.[1] ?? "" }
        Glyph { x: parent.width - 28; y: 8; name: "chevron-down"; side: 16; colour: app.look.soft }
        MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: list.open() }
    }
    Popup {
        id: list
        // Opens over the box, with the current choice where the box was.
        y: choice.long ? box.y + box.height + 4 : box.y - 4 - choice.current * 36
        width: choice.width; padding: 4
        onOpened: view.positionViewAtIndex(choice.current, ListView.Center)
        background: Rectangle { color: app.look.menu; border.color: app.look.menuEdge; radius: 8 }
        contentItem: ListView {
            id: view
            implicitHeight: Math.min(choice.options.length, 10) * 36
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: choice.options
            ScrollBar.vertical: ScrollBar { visible: choice.long; width: 10 }
            delegate: Rectangle {
                id: item
                required property var modelData
                required property int index
                width: view.width - (choice.long ? 10 : 0); height: 36; radius: 4
                color: pick.containsMouse || index === choice.current ? app.look.hover : "transparent"
                Rectangle { visible: item.index === choice.current; y: 10; width: 3; height: 16; radius: 1.5; color: app.look.link }
                Words { x: 12; width: parent.width - 24; height: parent.height; text: item.modelData[1] }
                MouseArea {
                    id: pick
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: { list.close(); if (item.modelData[0] !== choice.value) choice.picked(item.modelData[0]); }
                }
            }
        }
    }
}

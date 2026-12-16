import QtQuick

Item {
    id: section
    property string title
    property bool open: true
    width: parent.width; height: 42
    Glyph { x: 24; y: 15; side: 13; name: section.open ? "chevron-down" : "chevron-right" }
    Words { x: 59; y: 2; height: 40; text: section.title; font.pixelSize: app.look.px(14); font.weight: Font.DemiBold }
    MouseArea { width: 200; height: parent.height; onClicked: section.open = !section.open }
}

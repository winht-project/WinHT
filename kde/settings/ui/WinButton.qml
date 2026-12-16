import QtQuick

// Windows 11's push button: plain, or filled with the accent for the main choice.
Rectangle {
    id: button
    property string text
    property bool accent: false
    signal clicked()
    height: 32; radius: 4
    color: accent ? (mouse.pressed ? Qt.darker(app.look.link, 1.15) : mouse.containsMouse ? Qt.darker(app.look.link, 1.07) : app.look.link)
                  : mouse.pressed ? app.look.cardPress : mouse.containsMouse ? app.look.cardHover : app.look.field
    border.color: accent ? "transparent" : app.look.fieldEdge
    Accessible.role: Accessible.Button
    Accessible.name: text
    Words {
        anchors.centerIn: parent
        text: button.text
        color: button.accent ? (app.look.dark ? "#000000" : "#ffffff") : app.look.text
    }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: button.clicked() }
}

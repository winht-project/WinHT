import QtQuick

// A small button inside the password box.
Rectangle {
    id: button
    required property var lock
    property string glyph
    property string name
    readonly property bool held: mouse.pressed
    signal clicked()
    y: 4; width: 31; height: 27; radius: 3
    color: mouse.pressed ? "#10ffffff" : mouse.containsMouse ? "#1cffffff" : "transparent"
    Accessible.role: Accessible.Button
    Accessible.name: name
    Accessible.onPressAction: clicked()
    Glyph { anchors.centerIn: parent; name: button.glyph }
    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: button.lock.shown
        hoverEnabled: true
        onClicked: button.clicked()
    }
}

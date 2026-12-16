import QtQuick

Rectangle {
    id: button
    property string label
    property bool main: false  // what Enter presses
    signal clicked()
    width: 73; height: 22
    radius: 4
    color: !enabled ? "#f5f5f5" : mouse.pressed ? "#cce4f7" : mouse.containsMouse ? "#e0eef9" : "#fdfdfd"
    border.color: !enabled ? "#e3e3e3" : main || mouse.containsMouse ? "#0078d4" : "#d0d0d0"
    Accessible.role: Accessible.Button
    Accessible.name: label
    OldText { anchors.centerIn: parent; text: button.label; enabled: button.enabled }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: button.clicked() }
}

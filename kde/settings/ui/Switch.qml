import QtQuick

// Windows 11's toggle switch, with "On" or "Off" to its left.
Item {
    id: toggle
    property bool checked
    signal toggled(bool on)
    width: 40 + 12 + 26; height: parent ? parent.height : 20
    Accessible.role: Accessible.CheckBox
    Accessible.checked: checked

    Words { x: 0; height: parent.height; text: toggle.checked ? "On" : "Off" }
    Rectangle {
        id: track
        x: 38; y: (parent.height - height) / 2
        width: 40; height: 20; radius: 10
        color: toggle.checked ? (mouse.pressed ? Qt.darker(app.look.link, 1.1) : mouse.containsMouse ? Qt.lighter(app.look.link, 1.05) : app.look.link)
                              : mouse.containsMouse ? app.look.hover : "transparent"
        border.width: toggle.checked ? 0 : 1
        border.color: app.look.soft
        Rectangle {
            readonly property int size: mouse.pressed ? 14 : mouse.containsMouse ? 14 : 12
            width: mouse.pressed ? 17 : size; height: size; radius: size / 2
            y: (parent.height - height) / 2
            x: toggle.checked ? parent.width - width - (20 - size) / 2 - (mouse.pressed ? 1 : 0) : (20 - size) / 2 + (mouse.pressed ? 1 : 0)
            color: toggle.checked ? (app.look.dark ? "#000000" : "#ffffff") : app.look.soft
            Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: toggle.toggled(!toggle.checked)
    }
}

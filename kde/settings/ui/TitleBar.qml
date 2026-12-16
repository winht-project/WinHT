import QtQuick
import QtQuick.Window

// The back button, the app's name, room to drag the window, and its buttons.
Item {
    height: 48

    MouseArea {
        anchors.fill: parent
        property point start
        onPressed: mouse => start = Qt.point(mouse.x, mouse.y)
        onPositionChanged: mouse => {
            if (pressed && Math.abs(mouse.x - start.x) + Math.abs(mouse.y - start.y) > 4) app.startSystemMove();
        }
        onDoubleClicked: app.toggleMaximized()
    }
    Rectangle {
        x: 11; y: 10; width: 40; height: 36; radius: 4
        color: backMouse.containsMouse && app.history.length ? app.look.hover : "transparent"
        Accessible.role: Accessible.Button
        Accessible.name: "Back"
        Glyph { anchors.centerIn: parent; name: "back"; colour: app.history.length ? app.look.text : app.look.off }
        MouseArea { id: backMouse; anchors.fill: parent; hoverEnabled: true; onClicked: app.back() }
    }
    Text {
        x: 57; y: 20; height: 16
        text: "Settings"
        font: app.settings.titleFont
        color: app.active ? app.look.text : app.look.off
        verticalAlignment: Text.AlignVCenter
    }
    Row {
        anchors.right: parent.right
        Repeater {
            model: [["minimize", "Minimize"], [app.visibility === Window.Maximized ? "restore" : "maximize", "Maximize"], ["close", "Close"]]
            Rectangle {
                id: button
                required property var modelData
                required property int index
                width: 46; height: 40
                topRightRadius: index === 2 ? app.round : 0
                color: !mouse.containsMouse ? "transparent" : index === 2 ? (mouse.pressed ? "#c83c31" : "#c42b1c") : app.look.hover
                Accessible.role: Accessible.Button
                Accessible.name: modelData[1]
                Glyph {
                    anchors.centerIn: parent
                    name: button.modelData[0]
                    colour: button.index === 2 && mouse.containsMouse ? "#ffffff" : app.active ? app.look.text : app.look.off
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: button.index === 0 ? app.showMinimized() : button.index === 1 ? app.toggleMaximized() : app.close()
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Window

// The title bar: tabs, the + button, room to drag the window, and its buttons.
Rectangle {
    id: strip
    height: 40
    color: app.look.strip
    topLeftRadius: app.round; topRightRadius: app.round

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        property point start
        onPressed: mouse => start = Qt.point(mouse.x, mouse.y)
        onPositionChanged: mouse => {
            if (pressed && Math.abs(mouse.x - start.x) + Math.abs(mouse.y - start.y) > 4) app.startSystemMove();
        }
        onDoubleClicked: app.toggleMaximized()
    }

    Row {
        x: 8; y: 8
        height: 32
        Repeater {
            id: tabs
            model: app.explorer.tabs
            Item {
                id: tab
                required property var modelData
                required property int index
                readonly property bool front: index === app.explorer.current
                width: Math.min(240, (strip.width - 240) / tabs.count)
                height: 32
                Rectangle {
                    anchors.fill: parent
                    topLeftRadius: 8; topRightRadius: 8
                    color: tab.front ? app.look.bar : mouse.containsMouse || close.containsMouse ? app.look.hover : "transparent"
                }
                // The curves that join the front tab to the bar below it.
                Repeater {
                    model: tab.front ? [-1, 1] : []
                    Item {
                        required property int modelData
                        x: modelData < 0 ? -6 : tab.width; y: 26
                        width: 6; height: 6
                        clip: true
                        Rectangle { anchors.fill: parent; color: app.look.bar }
                        Rectangle { x: parent.modelData < 0 ? -6 : 0; y: -6; width: 12; height: 12; radius: 6; color: app.look.strip }
                    }
                }
                Rectangle {
                    visible: !tab.front && tab.index + 1 !== app.explorer.current
                    x: parent.width - 1; y: 8; width: 1; height: 16; color: app.look.line
                }
                Picture { x: 8; y: 8; name: tab.modelData.icon }
                Words {
                    x: 35; width: parent.width - x - 36; height: 32
                    text: tab.modelData.title
                    font.weight: tab.front ? Font.DemiBold : Font.Normal
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onPressed: mouse => { if (mouse.button === Qt.LeftButton) app.explorer.current = tab.index; }
                    onClicked: mouse => { if (mouse.button === Qt.MiddleButton) app.explorer.closeTab(tab.index); }
                }
                // Holding files over a tab for a moment brings it to the front.
                DropSpot {
                    id: drop
                    anchors.fill: parent
                    target: tab.modelData.searching ? "" : tab.modelData.location
                    Timer { interval: 600; running: drop.containsDrag && !tab.front; onTriggered: app.explorer.current = tab.index }
                }
                FlatButton {
                    id: close
                    x: parent.width - 32; y: 4
                    width: 24; height: 24
                    glyph: "close"; glyphSide: 16; two: false
                    tip: "Close tab (Ctrl+W)"
                    onClicked: app.explorer.closeTab(tab.index)
                }
            }
        }
        Item {
            width: 39; height: 32
            FlatButton {
                x: 7; y: 5
                width: 32; height: 24
                glyph: "add"; glyphSide: 16; two: false
                tip: "Add new tab (Ctrl+T)"
                onClicked: app.explorer.newTab("")
            }
        }
    }

    Row {
        anchors.right: parent.right
        Repeater {
            model: [["minimize", "Minimize"], [app.visibility === Window.Maximized ? "restore" : "maximize", "Maximize"], ["close", "Close"]]
            Rectangle {
                id: button
                required property var modelData
                required property int index
                width: 46; height: 32
                topRightRadius: index === 2 ? app.round : 0
                color: !mouse.containsMouse ? "transparent" : index === 2 ? (mouse.pressed ? "#c83c31" : "#c42b1c") : app.look.hover
                Accessible.role: Accessible.Button
                Accessible.name: modelData[1]
                Glyph {
                    anchors.centerIn: parent
                    name: button.modelData[0]
                    colour: button.index === 2 && mouse.containsMouse ? "#ffffff" : app.look.text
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

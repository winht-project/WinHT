import QtQuick
import QtQuick.Controls.Basic

// A drop-down list, with its old blue selection.
Rectangle {
    id: combo
    property var names: []
    property int at: 0
    signal picked(int index)
    height: 21
    color: list.visible ? "#cce4f7" : mouse.containsMouse ? "#e0eef9" : "#fdfdfd"
    border.color: list.visible || mouse.containsMouse ? "#0078d4" : "#d0d0d0"
    radius: list.visible ? 0 : 3
    OldText { x: 5; height: parent.height; verticalAlignment: Text.AlignVCenter; text: combo.names[combo.at] ?? "" }
    Glyph { x: parent.width - 15; y: 5; side: 11; name: "chevron-down"; colour: "#404040" }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: list.visible ? list.close() : list.open() }
    Popup {
        id: list
        y: combo.height; width: combo.width
        padding: 1
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        property int over: combo.at
        onOpened: over = combo.at
        background: Rectangle { color: "#ffffff"; border.color: "#0078d4" }
        contentItem: Column {
            Repeater {
                model: combo.names
                Rectangle {
                    id: row
                    required property string modelData
                    required property int index
                    width: combo.width - 2; height: 13
                    color: index === list.over ? "#0078d7" : "transparent"
                    OldText { x: 4; height: 13; verticalAlignment: Text.AlignVCenter; text: row.modelData; color: row.index === list.over ? "#ffffff" : "#000000" }
                    MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: list.over = row.index; onClicked: { list.close(); combo.picked(row.index); } }
                }
            }
        }
    }
}

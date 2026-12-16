import QtQuick

// The box behind a file: hovered, selected, and with an edge if it has the keyboard.
Rectangle {
    property int index
    property bool selected
    property bool hovered
    readonly property bool active: app.active && app.filesFocused
    color: selected ? (active ? app.look.chosen : app.look.idle) : hovered ? app.look.row : "transparent"
    border.width: selected && active && index === app.tab.model.focusRow ? 1 : 0
    border.color: app.look.chosenEdge
}

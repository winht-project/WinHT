import QtQuick

/** The fill behind a tile, row or button, and the ring for keyboard focus. */
Rectangle {
    property bool hovered: false
    property bool pressed: false
    property bool current: false
    property bool focused: false

    radius: 4
    color: pressed ? colours.pressed : hovered || current ? colours.hover : "transparent"

    Rectangle {
        anchors.fill: parent
        visible: parent.focused
        radius: 4
        color: "transparent"
        border.width: 2
        border.color: colours.focusRing
    }
}

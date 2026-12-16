import QtQuick

// A text box as on Windows' sign-in screen: clear until it's used or pointed at,
// with a blue line below while typing. What goes in it is its children.
Item {
    id: box
    required property var screen
    required property Item input
    property string hint
    default property alias content: inside.data

    width: 294; height: 36

    readonly property bool dark: screen.shown && (input.activeFocus || over.hovered)
    HoverHandler { id: over }
    Rectangle { anchors.fill: parent; radius: 5; color: "transparent"; border.color: "#16ffffff" }
    Item {
        x: 1; y: box.dark ? 2 : 34
        width: 292; height: 36 - y
        clip: true
        Rectangle { y: 2 - parent.y; width: 292; height: 34; radius: 4; color: box.input.activeFocus ? "#0078d4" : "#8bffffff" }
    }
    Rectangle { x: 1; y: 1; width: 292; height: 33; radius: 4; color: box.dark ? "#1e2440" : "transparent" }

    Text {
        x: 9; height: 34
        verticalAlignment: Text.AlignVCenter
        visible: !box.input.text
        text: box.hint
        color: "#c7c8d0"
        font { family: box.screen.family; pixelSize: 14 }
        renderType: Text.NativeRendering
    }
    Item { id: inside; anchors.fill: parent }
}

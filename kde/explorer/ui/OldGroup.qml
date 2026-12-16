import QtQuick

// A thin box with its name set into the top edge.
Item {
    property string title
    Rectangle { y: 7; width: parent.width; height: parent.height - 7; color: "transparent"; border.color: "#dcdcdc" }
    Rectangle { x: 6; width: name.implicitWidth + 6; height: 14; color: "#f9f9f9" }
    OldText { id: name; x: 9; text: parent.title }
}

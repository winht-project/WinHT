import QtQuick

// A text box. The one in use gets an accent line underneath.
Item {
    id: field
    property bool inUse: false
    height: 32
    clip: true
    Rectangle {
        anchors.fill: parent
        radius: 4
        color: field.inUse ? app.look.accent : app.look.field
    }
    Rectangle {
        visible: field.inUse
        width: parent.width
        height: parent.height - 2
        radius: 4
        color: app.look.fieldInUse
        border.color: app.look.dark ? "#2f2f2f" : "#e5e5e5"
    }
}

import QtQuick
import QtQuick.Controls.Basic

ToolTip {
    id: tip
    property bool shown: false
    visible: shown
    delay: 700
    y: parent ? parent.height + 6 : 0
    padding: 8
    contentItem: Words { text: tip.text }
    background: Rectangle { color: app.look.menu; border.color: app.look.menuEdge; radius: 4 }
}

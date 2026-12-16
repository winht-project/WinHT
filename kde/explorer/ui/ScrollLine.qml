import QtQuick
import QtQuick.Controls.Basic

// Windows 11's scroll bar: a thin line that widens under the mouse.
ScrollBar {
    id: bar
    property Flickable target
    parent: target.parent
    x: target.x + target.width - width; y: target.y; height: target.height
    width: 14
    orientation: Qt.Vertical
    size: target.visibleArea.heightRatio
    visible: size < 1
    minimumSize: 0.06
    padding: 4
    // Follows the list, and moves it while dragged.
    Binding on position { when: !bar.pressed; value: bar.target.visibleArea.yPosition }
    onPositionChanged: if (pressed) target.contentY = position * target.contentHeight
    contentItem: Item {
        Rectangle {
            anchors.right: parent.right
            width: bar.hovered || bar.pressed ? 6 : 2
            height: parent.height
            radius: 3
            color: app.look.dark ? "#9f9f9f" : "#868686"
        }
    }
}

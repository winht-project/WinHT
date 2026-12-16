import QtQuick
import QtQuick.Controls.Basic

// Windows 11's slider: a thin track filled with the accent, and a round thumb
// whose accent dot grows under the mouse and shrinks while dragged.
Slider {
    id: slider
    from: 0; to: 100; stepSize: 1
    width: 200; height: parent ? parent.height : 32
    property real current           // what it shows unless it's being dragged
    Binding on value { when: !slider.pressed; value: slider.current }
    signal moved2(int value)
    onMoved: moved2(Math.round(value))
    background: Item {
        x: slider.leftPadding; width: slider.availableWidth; height: slider.height
        Rectangle {
            y: (parent.height - height) / 2
            width: parent.width; height: 4; radius: 2
            color: app.look.dark ? "#9a9a9a" : "#8a8a8a"
            Rectangle { width: slider.visualPosition * parent.width; height: parent.height; radius: 2; color: app.look.link }
        }
    }
    handle: Rectangle {
        x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
        y: (slider.height - height) / 2
        width: 20; height: 20; radius: 10
        color: app.look.dark ? "#454545" : "#ffffff"
        border.color: app.look.dark ? "#2a2a2a" : "#d9d9d9"
        Rectangle {
            anchors.centerIn: parent
            readonly property int side: slider.pressed ? 10 : slider.hovered ? 14 : 12
            width: side; height: side; radius: side / 2
            color: app.look.link
            Behavior on width { NumberAnimation { duration: 80 } }
            Behavior on height { NumberAnimation { duration: 80 } }
        }
    }
    ToolTip {
        parent: slider.handle
        visible: slider.pressed
        y: -height - 8
        text: Math.round(slider.value)
        contentItem: Words { text: Math.round(slider.value); font.pixelSize: app.look.px(12) }
        background: Rectangle { color: app.look.menu; border.color: app.look.menuEdge; radius: 4 }
    }
}

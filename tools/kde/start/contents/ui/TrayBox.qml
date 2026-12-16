import QtQuick

/** Windows 11's highlight for the Start button and the right of the taskbar, measured from screenshots. */
Rectangle {
    id: box

    property bool pressed: false
    property bool dark: false

    radius: 4
    color: pressed ? colours.taskbarPressed : colours.taskbarHover
    border.color: pressed && dark ? "#07ffffff" : colours.taskbarStroke

    // A lighter edge at the top, except while the mouse is down.
    Rectangle {
        x: box.radius - 1
        width: parent.width - 2 * x
        height: 1
        visible: !box.pressed
        color: colours.taskbarStrokeTop
    }

    Colours {
        id: colours
        dark: box.dark
    }
}

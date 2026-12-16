import QtQuick

// The five dots that go round while Windows signs in.
Item {
    id: dots
    property int side: 32
    width: side; height: side
    Repeater {
        model: 5
        Item {
            id: dot
            required property int index
            anchors.fill: parent
            opacity: 0
            Rectangle { x: (dots.side - width) / 2; width: dots.side / 9; height: width; radius: width / 2; color: "#ffffff" }
            SequentialAnimation {
                running: dots.visible
                loops: Animation.Infinite
                PauseAnimation { duration: dot.index * 120 }
                PropertyAction { target: dot; property: "opacity"; value: 1 }
                RotationAnimation { target: dot; from: 180; to: 540; duration: 1100; easing.type: Easing.InOutCubic }
                RotationAnimation { target: dot; from: 180; to: 540; duration: 1100; easing.type: Easing.InOutCubic }
                PropertyAction { target: dot; property: "opacity"; value: 0 }
                PauseAnimation { duration: (4 - dot.index) * 120 + 400 }
            }
        }
    }
}

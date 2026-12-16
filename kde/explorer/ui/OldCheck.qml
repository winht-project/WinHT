import QtQuick

// A check box, or a radio button with "round". It only asks: "clicked" sets it.
Item {
    id: check
    property string label
    property bool on: false
    property bool some: false  // neither on nor off
    property bool round: false
    signal clicked()
    implicitWidth: words.x + words.implicitWidth; implicitHeight: 15
    Accessible.role: round ? Accessible.RadioButton : Accessible.CheckBox
    Accessible.name: label
    Accessible.checked: on
    readonly property bool full: on || some
    readonly property color blue: !enabled ? "#bfbfbf" : mouse.pressed ? "#3183ca" : mouse.containsMouse ? "#196ebf" : "#005fb8"
    Rectangle {
        y: 1; width: 13; height: 13
        radius: check.round ? 6.5 : 3
        color: check.full ? check.blue : !check.enabled ? "#f9f9f9" : mouse.pressed ? "#ebebeb" : mouse.containsMouse ? "#f0f0f0" : "#fcfcfc"
        border.color: check.full ? check.blue : check.enabled ? "#868686" : "#c5c5c5"
        Rectangle { visible: check.round && check.on; anchors.centerIn: parent; width: 5; height: 5; radius: 2.5; color: "#ffffff" }
        Glyph { visible: !check.round && check.on && !check.some; anchors.centerIn: parent; side: 11; name: "check"; colour: "#ffffff" }
        Rectangle { visible: check.some; anchors.centerIn: parent; width: 7; height: 1; color: "#ffffff" }
    }
    OldText { id: words; x: 17; height: 15; verticalAlignment: Text.AlignVCenter; text: check.label }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: check.clicked() }
}

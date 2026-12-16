import QtQuick

// A button with no edge until the mouse is over it.
Rectangle {
    id: button
    property string glyph
    property string label
    property string tip
    property int glyphSide: 16
    property bool arrow: false
    property bool on: false
    property bool two: true  // whether the icon has the accent colour in it
    property alias containsMouse: mouse.containsMouse
    property color inkColour: app.look.text
    signal clicked()
    implicitWidth: label ? content.implicitWidth + 20 : 36
    implicitHeight: 32
    radius: 4
    color: on || mouse.containsMouse ? (mouse.pressed ? app.look.press : app.look.hover) : "transparent"
    Accessible.role: Accessible.Button
    Accessible.name: label || tip
    Row {
        id: content
        anchors.centerIn: parent
        spacing: 8
        Glyph {
            visible: button.glyph !== ""
            name: button.glyph
            side: button.glyphSide
            colour: button.inkColour
            accent: button.two ? app.look.accent : button.inkColour
            anchors.verticalCenter: parent.verticalCenter
        }
        Words { visible: text !== ""; text: button.label; opacity: button.enabled ? 1 : 0.8; anchors.verticalCenter: parent.verticalCenter }
        Glyph { visible: button.arrow; name: "chevron-down"; side: 10; colour: app.look.soft; anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: button.clicked() }
    Tip { text: button.tip; shown: mouse.containsMouse && !mouse.pressed && button.tip !== "" }
}

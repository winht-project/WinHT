import QtQuick
import org.kde.kirigami as Kirigami

// A button in the corner of the screen: a line icon, a desktop icon or a word.
Item {
    id: button
    required property var lock
    property string glyph
    property string icon
    property string text
    property string name
    property bool chosen: false
    signal clicked()
    width: 48; height: 48
    opacity: enabled ? 1 : 0.4
    activeFocusOnTab: visible
    Accessible.role: Accessible.Button
    Accessible.name: name
    Accessible.onPressAction: clicked()
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()
    Keys.onEscapePressed: lock.hide()
    Rectangle {
        anchors { fill: parent; margins: 4 }
        radius: 4
        color: mouse.pressed ? "#66ffffff" : mouse.containsMouse || button.chosen ? "#22ffffff" : "transparent"
        border { width: button.activeFocus ? 2 : 0; color: "#ffffff" }
    }
    Glyph { anchors.centerIn: parent; visible: button.glyph !== ""; name: button.glyph }
    Kirigami.Icon { anchors.centerIn: parent; width: 22; height: 22; visible: button.icon !== ""; source: button.icon; color: "#ffffff" }
    Text {
        anchors.centerIn: parent
        text: button.text
        textFormat: Text.PlainText
        font { family: button.lock.family; pixelSize: 12; capitalization: Font.AllUppercase }
        color: "#ffffff"
        renderType: Text.NativeRendering
    }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: button.clicked() }

    // What it's for, after a moment. A word already says it.
    Timer { id: wait; interval: 700; running: mouse.containsMouse && !button.text; onTriggered: tip.visible = true }
    Rectangle {
        id: tip
        visible: false
        readonly property bool wanted: mouse.containsMouse && !mouse.pressed && !button.chosen
        onWantedChanged: if (!wanted) visible = false
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.top }
        width: words.implicitWidth + 18; height: 30
        color: "#232429"
        border.color: "#1a1b1e"
        Text {
            id: words
            anchors.centerIn: parent
            text: button.name
            textFormat: Text.PlainText
            color: "#cececf"
            font { family: button.lock.family; pixelSize: 12 }
            renderType: Text.NativeRendering
        }
    }
}

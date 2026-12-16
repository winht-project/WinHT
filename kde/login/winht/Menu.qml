import QtQuick

// A menu above a corner button. Each choice is {label, glyph, run, chosen}.
Rectangle {
    id: menu
    required property string family
    property var choices: []
    signal closed()
    function open() { visible = true; column.children[0]?.forceActiveFocus(); }
    function close() { if (visible) { visible = false; closed(); } }
    visible: false
    width: Math.max(133, column.widest + 47 + 19); height: column.height + 4
    radius: 4
    color: "#2a2b3c"
    border.color: "#14ffffff"
    Column {
        id: column
        x: 2; y: 2; width: parent.width - 4
        readonly property real widest: Math.max(0, ...children.map(child => child.words ?? 0))
        Repeater {
            model: menu.choices
            Rectangle {
                id: choice
                required property var modelData
                readonly property real words: label.implicitWidth
                width: parent.width; height: 40; radius: 3
                color: activeFocus ? "#12ffffff" : "transparent"
                activeFocusOnTab: true
                function run() { menu.close(); modelData.run(); }
                Accessible.role: Accessible.MenuItem
                Accessible.name: label.text
                Accessible.onPressAction: run()
                Keys.onReturnPressed: run()
                Keys.onEnterPressed: run()
                Keys.onSpacePressed: run()
                Keys.onEscapePressed: menu.close()
                Keys.onDownPressed: nextItemInFocusChain(true)?.forceActiveFocus()
                Keys.onUpPressed: nextItemInFocusChain(false)?.forceActiveFocus()
                // The one in use has a short blue line, as in Windows' menus.
                Rectangle { x: 2; y: 12; width: 3; height: 16; radius: 1.5; color: "#4cc2ff"; visible: choice.modelData.chosen === true }
                Glyph { x: 17; anchors.verticalCenter: parent.verticalCenter; name: choice.modelData.glyph ?? "" }
                Text {
                    id: label
                    x: choice.modelData.glyph ? 45 : 17; height: parent.height
                    verticalAlignment: Text.AlignVCenter
                    text: choice.modelData.label
                    textFormat: Text.PlainText
                    color: "#ffffff"
                    font { family: menu.family; pixelSize: 14 }
                    renderType: Text.NativeRendering
                }
                MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: choice.forceActiveFocus(); onClicked: choice.run() }
            }
        }
    }
}

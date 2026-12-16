import QtQuick

// A name and its value, in an Expander: "Processor   Intel Core i7 ...".
// The value can be selected and copied, as in Windows.
Item {
    property string name
    property string value
    width: parent ? parent.width : 0
    height: Math.max(30, valueText.contentHeight + 10)
    visible: !!value
    Words { x: 59; width: 170; height: 30; text: parent.name; color: app.look.soft }
    TextEdit {
        id: valueText
        x: 240; y: 15 - Math.round(font.pixelSize * 0.7); width: parent.width - x - 24
        text: parent.value
        font.family: app.look.family; font.pixelSize: app.look.px(14)
        color: app.look.text
        readOnly: true; selectByMouse: true
        wrapMode: TextEdit.Wrap
        selectionColor: app.look.accent
        selectedTextColor: app.look.dark ? "#000000" : "#ffffff"
    }
}

import QtQuick

Text {
    property int size: 12

    font.family: ["WinHT Sans", "Selawik"].find(f => Qt.fontFamilies().includes(f)) ?? Application.font.family
    font.pixelSize: size
    color: colours.text
    elide: Text.ElideRight
    textFormat: Text.PlainText
    renderType: Text.NativeRendering
}

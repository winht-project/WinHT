import QtQuick

Text {
    color: enabled ? "#000000" : "#a0a0a0"
    font.family: app.look.family
    font.pixelSize: app.look.px(11)
    textFormat: Text.PlainText
    elide: wrapMode === Text.NoWrap ? Text.ElideMiddle : Text.ElideNone
}

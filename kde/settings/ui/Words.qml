import QtQuick

Text {
    color: enabled ? app.look.text : app.look.off
    font.family: app.look.family
    font.pixelSize: app.look.px(14)
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
    textFormat: Text.PlainText
}

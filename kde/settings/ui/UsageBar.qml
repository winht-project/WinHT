import QtQuick

// How full something is: the accent over a grey line, as Storage shows it.
Rectangle {
    id: bar
    property real share: 0          // 0 to 1
    property bool warn: share >= 0.9
    height: 4; radius: 2
    color: app.look.dark ? "#4dffffff" : "#33000000"
    Rectangle {
        width: Math.max(bar.share > 0 ? bar.height : 0, Math.min(1, bar.share) * bar.width); height: parent.height; radius: 2
        color: bar.warn ? (app.look.dark ? "#ff99a4" : "#c42b1c") : app.look.link
    }
}

import QtQuick
import QtQuick.Window

// Shows how far a copy or move has got. The bar is for everything together.
Window {
    id: window
    required property var job
    title: job.title
    width: 400; height: 150
    minimumWidth: width; maximumWidth: width
    minimumHeight: height; maximumHeight: height
    flags: Qt.Dialog
    color: "#f0f0f0"
    visible: true
    property bool over: false
    onVisibleChanged: if (!visible) { if (!over) job.cancel(); destroy(200); }
    Connections { target: window.job; function onFinished() { window.over = true; window.close(); } }
    Shortcut { sequence: "Esc"; onActivated: window.close() }

    OldText { x: 14; y: 12; width: parent.width - 28; text: window.job.heading; elide: Text.ElideMiddle }
    Rectangle {
        x: 14; y: 36; width: parent.width - 28; height: 16
        color: "#e6e6e6"; border.color: "#bcbcbc"
        Rectangle { x: 1; y: 1; height: parent.height - 2; width: Math.round((parent.width - 2) * window.job.fraction); color: "#06b025" }
    }
    OldText { x: 14; y: 60; width: parent.width - 28; text: "Name: " + window.job.name }
    OldText { x: 14; y: 78; width: parent.width - 28; text: "Time remaining: " + window.job.remaining }
    OldText { x: 14; y: 96; width: parent.width - 28; text: "Speed: " + window.job.speed + (window.job.sizes ? "   (" + window.job.sizes + ")" : "") }
    OldButton { x: parent.width - 87; y: parent.height - 34; label: "Cancel"; onClicked: window.close() }
}

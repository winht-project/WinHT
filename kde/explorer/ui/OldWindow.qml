import QtQuick
import QtQuick.Window

// The frame of Properties and Folder Options: a title, tabs, and OK, Cancel and
// Apply. Windows keeps these light in dark mode too.
Window {
    id: dialog
    property string icon
    property var tabs: []   // [title, component]
    property int at: 0
    property bool changed: false
    signal applied()
    signal accepted()
    readonly property color paper: "#f9f9f9"
    readonly property color seam: "#e5e5e5"
    width: 363; height: 481
    minimumWidth: width; maximumWidth: width
    minimumHeight: height; maximumHeight: height
    flags: Qt.Dialog | Qt.FramelessWindowHint
    color: "transparent"
    visible: true
    onVisibleChanged: if (!visible) destroy(200)
    Shortcut { sequence: "Esc"; onActivated: dialog.close() }
    Shortcut { sequences: ["Return", "Enter"]; onActivated: dialog.accepted() }

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: "#f0f0f0"
        border.color: "#b3b3b3"
        Rectangle { x: 1; y: 1; width: parent.width - 2; height: 31; color: "#f3f3f3"; topLeftRadius: 7; topRightRadius: 7 }
        MouseArea { width: parent.width; height: 32; onPressed: dialog.startSystemMove() }
        Picture { x: 9; y: 7; name: dialog.icon; visible: name !== "" }
        Words { x: dialog.icon ? 31 : 10; y: 0; width: parent.width - x - 40; height: 29; text: dialog.title; color: "#1a1a1a"; font: app.explorer.titleFont }
        Rectangle {
            x: parent.width - 33; width: 32; height: 31; y: 1; topRightRadius: 7
            color: shut.containsMouse ? "#c42b1c" : "transparent"
            Glyph { anchors.centerIn: parent; side: 14; name: "close"; colour: shut.containsMouse ? "#ffffff" : "#1a1a1a" }
            MouseArea { id: shut; anchors.fill: parent; hoverEnabled: true; onClicked: dialog.close() }
        }
        Rectangle { x: 7; y: 58; width: parent.width - 16; height: parent.height - 97; color: dialog.paper; border.color: dialog.seam }
        Row {
            x: 9; y: 38
            Repeater {
                model: dialog.tabs
                Item {
                    id: tab
                    required property var modelData
                    required property int index
                    readonly property bool front: index === dialog.at
                    width: Math.round(name.implicitWidth) + 12; height: 21
                    z: front ? 1 : 0
                    Rectangle {
                        x: tab.front ? -2 : 0; y: tab.front ? 0 : 2
                        width: parent.width + (tab.front ? 4 : 1); height: 21 - y
                        color: tab.front ? dialog.paper : mouse.containsMouse ? "#e9f3fb" : "#f3f3f3"
                        border.color: dialog.seam
                        Rectangle { visible: tab.front; x: 1; y: parent.height - 1; width: parent.width - 2; height: 1; color: dialog.paper }
                    }
                    OldText { id: name; anchors.horizontalCenter: parent.horizontalCenter; y: tab.front ? 2 : 4; text: tab.modelData[0] }
                    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: dialog.at = tab.index }
                }
            }
        }
        // Every tab stays, so what was changed on one isn't lost on another.
        Repeater {
            model: dialog.tabs
            Loader {
                required property var modelData
                required property int index
                x: 8; y: 60; width: parent.width - 17; height: parent.height - 99
                visible: index === dialog.at
                sourceComponent: modelData[1]
            }
        }
        Row {
            x: parent.width - width - 8; y: parent.height - 31; spacing: 8
            OldButton { label: "OK"; main: true; onClicked: dialog.accepted() }
            OldButton { label: "Cancel"; onClicked: dialog.close() }
            OldButton { label: "Apply"; enabled: dialog.changed; onClicked: dialog.applied() }
        }
    }
}

import QtQuick
import QtQuick.Controls.Basic

// A Windows 11 menu, made from a list and thrown away after use. Entries are:
//   {label, glyph or icon, mark, keys, off, run}   {label, sub: [...], room}
//   {line: true}   {buttons: [{glyph, label, off, run}]}
// "old" gives the smaller one from "Show more options". It has its own window,
// so it can reach past the edge of the explorer's.
Menu {
    id: menu
    property var entries: []
    property int room: 267
    property bool old: false
    property bool marks: entries.some(each => each.mark !== undefined)
    readonly property int tall: old ? 24 : 32
    popupType: Popup.Window
    width: room
    padding: old ? 4 : 5
    leftPadding: 0; rightPadding: 0
    overlap: old ? 3 : 7
    cascade: true
    Component.onCompleted: {
        for (const entry of entries) {
            if (entry.line) addItem(line.createObject(menu.contentItem));
            else if (entry.buttons) addItem(buttons.createObject(menu.contentItem, {entry: entry}));
            else if (entry.sub) {
                // Qt makes the entry that opens the smaller menu from "delegate".
                addMenu(Qt.createComponent("WinMenu.qml").createObject(menu, {entries: entry.sub, room: entry.room ?? 200, old: menu.old, title: entry.label, enabled: !entry.off, entry: entry}));
            } else addItem(action.createObject(menu.contentItem, {entry: entry}));
        }
    }
    property var entry: ({})  // the one that opened this menu

    background: Rectangle { color: app.look.menu; border.color: app.look.menuEdge; radius: menu.old ? 3 : 8 }
    delegate: Line { entry: subMenu ? subMenu.entry : ({}) }
    Component { id: action; Line { onTriggered: entry.run() } }
    Component {
        id: line
        MenuSeparator {
            padding: 0; topPadding: menu.old ? 3 : 4; bottomPadding: menu.old ? 3 : 4
            contentItem: Rectangle { implicitHeight: 1; implicitWidth: 10; color: app.look.divider }
        }
    }
    Component {
        id: buttons
        MenuItem {
            id: strip
            property var entry
            implicitHeight: 52; padding: 0
            background: null
            contentItem: Row {
                leftPadding: 5
                Repeater {
                    model: strip.entry.buttons
                    Rectangle {
                        id: button
                        required property var modelData
                        width: (menu.room - 10) / strip.entry.buttons.length; height: 48
                        radius: 4
                        color: mouse.containsMouse && !modelData.off ? app.look.hover : "transparent"
                        opacity: modelData.off ? 0.4 : 1
                        Glyph { anchors.horizontalCenter: parent.horizontalCenter; y: 7; name: button.modelData.glyph }
                        Words { width: parent.width; y: 27; horizontalAlignment: Text.AlignHCenter; text: button.modelData.label; font.pixelSize: app.look.px(11) }
                        MouseArea {
                            id: mouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !button.modelData.off
                            onClicked: { menu.dismiss(); button.modelData.run(); }
                        }
                    }
                }
            }
        }
    }
    component Line: MenuItem {
        id: item
        property var entry: ({})
        implicitHeight: menu.tall
        enabled: !entry.off
        padding: 0
        indicator: null
        arrow: Glyph {
            visible: !!item.subMenu
            x: item.width - (menu.old ? 22 : 29); y: (item.height - side) / 2
            side: menu.old ? 11 : 13
            name: "chevron-right"
        }
        background: Item {
            Rectangle {
                x: 5; y: menu.old ? 0 : 2; width: parent.width - 10; height: parent.height - 2 * y
                radius: menu.old ? 2 : 4
                color: item.highlighted && item.enabled ? (item.down ? app.look.press : app.look.hover) : "transparent"
            }
        }
        contentItem: Item {
            readonly property int shift: menu.marks ? (menu.old ? 24 : 28) : 0
            Glyph { x: 15; anchors.verticalCenter: parent.verticalCenter; name: item.entry.mark ?? "" }
            Glyph { x: (menu.old ? 10 : 15) + parent.shift; anchors.verticalCenter: parent.verticalCenter; name: item.entry.glyph ?? ""; visible: !menu.old || name === "terminal" }
            Picture { x: (menu.old ? 10 : 15) + parent.shift; anchors.verticalCenter: parent.verticalCenter; name: item.entry.icon ?? "" }
            Words {
                // Without any icon, the names start where the icons would.
                readonly property bool plain: !menu.old && !menu.entries.some(each => each.glyph || each.icon)
                x: (plain ? 15 : menu.old ? 37 : 43) + parent.shift
                width: (keys.text ? keys.x : parent.width - (item.subMenu ? 30 : 8)) - x - 4
                height: parent.height
                text: item.entry.label ?? ""
                enabled: item.enabled
                font.pixelSize: app.look.px(menu.old ? 12 : 14)
            }
            Words {
                id: keys
                x: parent.width - width - (menu.old ? 20 : 16)
                height: parent.height
                text: item.entry.keys ?? ""
                enabled: item.enabled
                color: menu.old ? app.look.text : app.look.soft
                font.pixelSize: app.look.px(12)
            }
        }
    }
}

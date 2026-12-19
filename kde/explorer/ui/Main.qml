import QtQuick
import QtQuick.Window

// WinHT's file explorer. explorer.py has the parts that read files.
Window {
    id: app
    required property var explorer
    readonly property var tab: explorer.tab
    readonly property bool folder: tab.location.startsWith("/") || tab.searching !== ""
    readonly property bool details: tab.view === "details"
    readonly property bool filled: visibility === Window.Maximized || visibility === Window.FullScreen
    readonly property int round: filled ? 0 : 8
    readonly property bool filesFocused: body.activeFocus && tab.renaming === ""
    property string note
    property var hint: null     // what letting go of dragged files would do
    property string picked: shown.item?.chosen ?? ""  // on Home or This PC
    property Commands commands: Commands { }
    property Look look: Look { dark: app.explorer.dark; accent: app.explorer.accent; family: app.explorer.font; scale: app.explorer.textScale; wallpaper: app.active ? app.explorer.wallpaper : "#808080" }

    function toggleMaximized() { if (visibility === Window.Maximized) showNormal(); else showMaximized(); }
    function focusFiles() { body.forceActiveFocus(); }
    function say(words) { note = words; quiet.restart(); }
    // Menus open where the mouse was clicked, or under a button. Wayland puts a
    // menu beside the item it belongs to, so a tiny one goes where the click was.
    property point clicked
    Item { id: spot; x: app.clicked.x; y: app.clicked.y; width: 1; height: 1 }
    function openMenu(entries, room, old) {
        // Later, as "Show more options" comes from a menu that is closing.
        Qt.callLater(() => menus.createObject(page, {entries: entries, room: room, old: old}).popup(spot, 0, 0));
    }
    function openMenuAt(button, entries, room) {
        menus.createObject(page, {entries: entries, room: room}).popup(button, 0, button.height + 4);
    }
    function openDialog(file, values) { Qt.createComponent(file).createObject(app, Object.assign({transientParent: app}, values)); }
    Component {
        id: menus
        WinMenu {
            onClosed: {
                if (app.tab.renaming === "") app.focusFiles();
                destroy(1000);
            }
        }
    }
    Connections {
        target: app.explorer.actions
        function onSaid(words) { app.say(words); }
        function onCopying(job) { app.openDialog("ProgressWindow.qml", {job: job}); }
    }
    Timer { id: quiet; interval: 6000; onTriggered: app.note = "" }

    width: 1116; height: 672
    minimumWidth: 640; minimumHeight: 320
    visible: true
    title: tab.title
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"
    Component.onCompleted: focusFiles()

    Shortcut { sequence: "Ctrl+T"; onActivated: app.explorer.newTab("") }
    Shortcut { sequence: "Ctrl+W"; onActivated: app.explorer.closeTab(app.explorer.current) }
    Shortcut { sequence: "Ctrl+Tab"; onActivated: app.explorer.current = (app.explorer.current + 1) % app.explorer.tabs.length }
    Shortcut { sequence: "Alt+Left"; onActivated: app.tab.back() }
    Shortcut { sequence: "Alt+Right"; onActivated: app.tab.forward() }
    Shortcut { sequence: "Alt+Up"; onActivated: app.tab.up() }
    Shortcut { sequence: "F5"; onActivated: app.tab.refresh() }
    Shortcut { sequences: ["Ctrl+L", "Alt+D", "F4"]; onActivated: addressBar.editAddress() }
    Shortcut { sequences: ["Ctrl+F", "Ctrl+E", "F3"]; onActivated: addressBar.editSearch() }
    Shortcut { sequence: "Ctrl+A"; enabled: app.filesFocused; onActivated: app.tab.model.selectAll() }
    Shortcut { sequence: "Ctrl+C"; enabled: app.filesFocused; onActivated: app.commands.copy() }
    Shortcut { sequence: "Ctrl+X"; enabled: app.filesFocused; onActivated: app.commands.cut() }
    Shortcut { sequence: "Ctrl+V"; enabled: app.filesFocused; onActivated: app.commands.paste() }
    Shortcut { sequence: "Ctrl+Z"; enabled: app.filesFocused; onActivated: app.commands.act.undo() }
    Shortcut { sequence: "Delete"; enabled: app.filesFocused; onActivated: app.commands.remove() }
    Shortcut { sequence: "F2"; enabled: app.filesFocused; onActivated: app.commands.rename() }
    Shortcut { sequences: ["Alt+Return", "Alt+Enter"]; onActivated: app.commands.properties() }
    Shortcut { sequence: "Ctrl+Shift+N"; onActivated: app.commands.create("folder") }
    Shortcut { sequence: "Ctrl+Shift+C"; enabled: app.filesFocused; onActivated: app.commands.act.copyPaths(app.tab.model.paths()) }
    Shortcut { sequence: "Ctrl+Shift+1"; onActivated: app.tab.view = "extra" }
    Shortcut { sequence: "Ctrl+Shift+2"; onActivated: app.tab.view = "large" }
    Shortcut { sequence: "Ctrl+Shift+3"; onActivated: app.tab.view = "medium" }
    Shortcut { sequence: "Ctrl+Shift+6"; onActivated: app.tab.view = "details" }

    Rectangle {
        id: page
        anchors.fill: parent
        radius: app.round
        color: app.look.page

        TabStrip { id: tabs; width: parent.width }
        AddressBar { id: addressBar; y: 40; width: parent.width }
        Rectangle { y: 88; width: parent.width; height: 1; color: app.look.line }
        CommandBar { id: commands; y: 89; width: parent.width; height: 47 }
        SideBar { id: sidebar; y: 136; width: 160; height: status.y - y }
        Rectangle { x: 159; y: 136; width: 1; height: status.y - y; color: app.look.sideEdge }

        FocusScope {
            id: body
            focus: true
            x: 160; y: 136
            width: parent.width - x; height: status.y - y
            Loader {
                id: shown
                anchors.fill: parent
                focus: true
                // A fresh page for each tab, so its place in the list is its own.
                sourceComponent: app.folder ? (app.details ? details : icons) : app.tab.location === "pc" ? pc : home
                onLoaded: if (body.activeFocus) item.forceActiveFocus()
            }
            Component { id: details; DetailsView { focus: true } }
            Component { id: icons; IconsView { focus: true } }
            Component { id: home; HomePage { focus: true } }
            Component { id: pc; PcPage { focus: true } }
            Words {
                visible: app.folder && app.tab.model.count === 0
                anchors.horizontalCenter: parent.horizontalCenter
                y: app.details ? 40 : 14
                text: app.tab.message || (app.tab.searching ? "No items match your search." : "This folder is empty.")
            }
        }

        Rectangle {
            id: status
            y: parent.height - height
            width: parent.width; height: 26
            color: app.look.status
            bottomLeftRadius: app.round; bottomRightRadius: app.round
            Row {
                x: 15; height: parent.height
                spacing: 9
                Words {
                    height: parent.height
                    readonly property int count: app.folder ? app.tab.model.count : app.tab.location === "pc" ? app.explorer.disks.length : app.explorer.pinned.length
                    text: app.note || (count === 1 ? "1 item" : count + " items")
                }
                Words {
                    readonly property int count: app.folder ? app.tab.model.selectedCount : 0
                    visible: !app.note && count > 0
                    height: parent.height; leftPadding: 10
                    text: (count === 1 ? "1 item selected" : count + " items selected") + "  " + app.tab.model.selectedSize
                }
            }
            Row {
                x: parent.width - width - 4; y: 1
                visible: app.folder
                Repeater {
                    model: [["view-details", "details"], ["view-large", "large"]]
                    Rectangle {
                        id: pick
                        required property var modelData
                        readonly property bool here: app.tab.view === modelData[1]
                        width: 24; height: 24
                        color: here ? (app.look.dark ? "#505050" : "#e5f3fb") : "transparent"
                        border.width: here ? 1 : 0
                        border.color: app.look.dark ? "#9a9a9a" : "#26a0da"
                        Glyph { anchors.centerIn: parent; name: pick.modelData[0]; side: 14 }
                        MouseArea { anchors.fill: parent; onClicked: app.tab.view = pick.modelData[1] }
                    }
                }
            }
        }
        Rectangle {
            visible: !!app.hint
            x: Math.min((app.hint?.x ?? 0) + 14, parent.width - width - 6); y: Math.min((app.hint?.y ?? 0) + 18, parent.height - height - 6)
            width: says.x + says.implicitWidth + 8; height: 22
            color: app.look.menu; border.color: app.look.menuEdge
            Glyph { x: 6; y: 5; side: 12; name: app.hint?.copy ? "add" : "forward"; colour: app.look.accent }
            Words { id: says; x: 24; height: 22; text: app.hint?.text ?? "" }
        }
        // The window's edge, over everything.
        Rectangle { anchors.fill: parent; radius: app.round; color: "transparent"; border.width: app.filled ? 0 : 1; border.color: app.look.edge }
    }

    // The edges resize the window, as it has no frame from KDE.
    Repeater {
        model: app.filled ? [] : [[Qt.LeftEdge, 0, 8, 4, -16], [Qt.RightEdge, -4, 8, 4, -16], [Qt.TopEdge, 8, 0, -16, 4], [Qt.BottomEdge, 8, -4, -16, 4],
            [Qt.LeftEdge | Qt.TopEdge, 0, 0, 8, 8], [Qt.RightEdge | Qt.TopEdge, -8, 0, 8, 8], [Qt.LeftEdge | Qt.BottomEdge, 0, -8, 8, 8], [Qt.RightEdge | Qt.BottomEdge, -8, -8, 8, 8]]
        MouseArea {
            required property var modelData
            readonly property int edges: modelData[0]
            x: modelData[1] < 0 ? app.width + modelData[1] : modelData[1]
            y: modelData[2] < 0 ? app.height + modelData[2] : modelData[2]
            width: modelData[3] < 0 ? app.width + modelData[3] : modelData[3]
            height: modelData[4] < 0 ? app.height + modelData[4] : modelData[4]
            cursorShape: edges === Qt.LeftEdge || edges === Qt.RightEdge ? Qt.SizeHorCursor : edges === Qt.TopEdge || edges === Qt.BottomEdge ? Qt.SizeVerCursor
                : edges === (Qt.LeftEdge | Qt.TopEdge) || edges === (Qt.RightEdge | Qt.BottomEdge) ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor
            onPressed: app.startSystemResize(edges)
        }
    }
}

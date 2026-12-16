import QtQuick
import QtQuick.Window

// WinHT's Settings app. settings.py has the parts that read and change things.
Window {
    id: app
    required property var settings
    property string page: settings.page
    property var history: []
    readonly property bool filled: visibility === Window.Maximized || visibility === Window.FullScreen
    readonly property int round: filled ? 0 : 8
    property Look look: Look { dark: app.settings.dark; accent: app.settings.accent; family: app.settings.font; scale: (app.settings.prefs["text/scale"] ?? 100) / 100; wallpaper: app.active ? app.settings.wallpaper : "#808080" }

    // The sidebar. A page WinHT doesn't have yet names KDE's page instead.
    readonly property var pages: [
        {id: "home", name: "Home", icon: "home"},
        {id: "system", name: "System", icon: "system"},
        {id: "bluetooth", name: "Bluetooth & devices", icon: "bluetooth"},
        {id: "network", name: "Network & internet", icon: "network"},
        {id: "personalization", name: "Personalization", icon: "personalization"},
        {id: "apps", name: "Apps", icon: "apps"},
        {id: "accounts", name: "Accounts", icon: "accounts"},
        {id: "time", name: "Time & language", icon: "time"},
        {id: "accessibility", name: "Accessibility", icon: "accessibility"},
        {id: "privacy", name: "Privacy & security", icon: "privacy"},
        {id: "updates", name: "Updates", icon: "updates"},
        // Pages inside a section, reached from its rows.
        {id: "display", name: "Display", parent: "system"},
        {id: "sound", name: "Sound", parent: "system"},
        {id: "notifications", name: "Notifications", parent: "system"},
        {id: "power", name: "Power", parent: "system"},
        {id: "storage", name: "Storage", parent: "system"},
        {id: "tempfiles", name: "Temporary files", parent: "storage"},
        {id: "about", name: "About", parent: "system"},
        {id: "background", name: "Background", parent: "personalization"},
        {id: "colors", name: "Colors", parent: "personalization"},
        {id: "start", name: "Start", parent: "personalization"},
        {id: "mouse", name: "Mouse", parent: "bluetooth"},
        {id: "keyboard", name: "Keyboard", parent: "bluetooth"},
        {id: "textsize", name: "Text size", parent: "accessibility"},
        {id: "taskbar", name: "Taskbar", parent: "personalization"},
        {id: "updatehistory", name: "Update history", parent: "updates"}
    ]
    readonly property var sections: pages.filter(each => !each.parent)
    // The sidebar's section, however deep the page is: Temporary files is in Storage, in System.
    readonly property string section: {
        let here = current;
        while (here.parent) here = pages.find(each => each.id === here.parent) ?? {};
        return here.id ?? "home";
    }
    readonly property var files: ({home: "HomePage.qml", mouse: "MousePage.qml", keyboard: "KeyboardPage.qml", textsize: "TextSizePage.qml", apps: "AppsPage.qml", accounts: "AccountsPage.qml", accessibility: "AccessibilityPage.qml", privacy: "PrivacyPage.qml", bluetooth: "BluetoothPage.qml", start: "StartPage.qml", taskbar: "TaskbarPage.qml", time: "TimePage.qml", power: "PowerPage.qml", notifications: "NotificationsPage.qml", network: "NetworkPage.qml", updates: "UpdatesPage.qml", personalization: "PersonalizationPage.qml", display: "DisplayPage.qml", sound: "SoundPage.qml",
                                   background: "BackgroundPage.qml", colors: "ColorsPage.qml", about: "AboutPage.qml", storage: "StoragePage.qml", tempfiles: "TempFilesPage.qml", updatehistory: "UpdateHistoryPage.qml"})
    readonly property var current: pages.find(each => each.id === page) ?? pages[0]

    function go(id) {
        const target = pages.find(each => each.id === id);
        if (target?.kde) { settings.openKde(target.kde); return; }
        if (!target || id === page) return;
        history = history.concat([page]);
        page = id;
    }
    function back() {
        if (!history.length) return;
        page = history[history.length - 1];
        history = history.slice(0, -1);
    }
    function renamePc() { renameDialog.ask(); }
    function tryOut(apply, undo) { keepDialog.tryOut(apply, undo); }
    function toggleMaximized() { if (visibility === Window.Maximized) showNormal(); else showMaximized(); }

    width: 1100; height: 760
    minimumWidth: 700; minimumHeight: 420
    visible: true
    title: "Settings"
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"

    Shortcut { sequences: ["Alt+Left", "Back"]; onActivated: app.back() }
    Shortcut { sequences: ["Ctrl+F", "Ctrl+E"]; onActivated: search.edit() }

    Rectangle {
        id: frame
        anchors.fill: parent
        radius: app.round
        color: app.look.window

        TitleBar { id: titleBar; width: parent.width }
        SearchBox { id: search; x: (parent.width - width) / 2; y: 8; width: Math.min(514, parent.width - 400) }

        // Who is using it, then the sidebar.
        Item {
            id: side
            y: 48; width: 315; height: parent.height - y
            Rectangle {
                x: 23; y: 13; width: 60; height: 60; radius: 30
                color: app.look.dark ? "#3a3a3a" : "#d6d6d6"
                clip: true
                Image {
                    visible: !!app.settings.userPicture
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    source: app.settings.userPicture ? "file://" + app.settings.userPicture : ""
                    sourceSize: Qt.size(120, 120)
                    layer.enabled: false
                }
                Icon { visible: !app.settings.userPicture; anchors.centerIn: parent; side: 32; name: "user-identity" }
            }
            Column {
                x: 95; y: 43 - height / 2
                Words { text: app.settings.userName; font.weight: Font.DemiBold }
                Words { text: "Local Account"; font.pixelSize: app.look.px(12) }
            }

            Column {
                x: 23; y: 100
                spacing: 4
                Repeater {
                    model: app.sections
                    Rectangle {
                        id: nav
                        required property var modelData
                        readonly property bool here: app.section === modelData.id
                        width: 280; height: 36; radius: 4
                        color: here || (navMouse.containsMouse && !navMouse.pressed) ? (here ? app.look.navChosen : app.look.navHover) : navMouse.pressed ? app.look.navHover : "transparent"
                        Accessible.role: Accessible.PageTab
                        Accessible.name: modelData.name
                        Rectangle { visible: nav.here; y: 10; width: 3; height: 16; radius: 1.5; color: app.look.link }
                        Image {
                            x: 12; y: 10; width: 16; height: 16
                            source: Qt.resolvedUrl(`../icons/${nav.modelData.icon}.svg`)
                            sourceSize: Qt.size(64, 64)
                            smooth: true; mipmap: true
                        }
                        Words { x: 44; height: parent.height; text: nav.modelData.name }
                        MouseArea { id: navMouse; anchors.fill: parent; hoverEnabled: true; onClicked: app.go(nav.modelData.id) }
                    }
                }
            }
        }

        // The title, or "Section  >  Page" with the section a way back.
        Row {
            x: side.width + 16; y: 57; height: 40
            spacing: 12
            // Every page above this one, nearest last: System  >  Storage  >  Temporary files.
            Repeater {
                model: {
                    const above = [];
                    let here = app.current;
                    while (here.parent) { here = app.pages.find(each => each.id === here.parent) ?? {}; above.unshift(here); }
                    return above;
                }
                Row {
                    id: crumb
                    required property var modelData
                    height: parent.height; spacing: 12
                    Words {
                        height: parent.height
                        text: crumb.modelData.name ?? ""
                        font.pixelSize: app.look.px(28); font.weight: Font.DemiBold
                        color: crumbMouse.containsMouse ? app.look.text : app.look.soft
                        MouseArea { id: crumbMouse; anchors.fill: parent; hoverEnabled: true; onClicked: app.go(crumb.modelData.id) }
                    }
                    Glyph { y: 13; side: 16; name: "chevron-right"; colour: app.look.soft }
                }
            }
            Words { height: parent.height; text: app.current.name; font.pixelSize: app.look.px(28); font.weight: Font.DemiBold }
        }
        Loader {
            id: shown
            x: side.width + 16; y: 115
            width: parent.width - x - 5; height: parent.height - y - 1
            source: app.files[app.current.id] ?? "SystemPage.qml"
        }

        KeepDialog { id: keepDialog }
        RenameDialog { id: renameDialog }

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

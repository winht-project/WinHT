import QtQuick
import QtQuick.Controls.Basic

// "Find a setting": matches the pages and what is on them, in a list under the box.
Item {
    id: search
    height: 32
    function edit() { input.forceActiveFocus(); input.selectAll(); }

    // Everything that can be found, and where it is.
    readonly property var places: app.pages.map(each => ({name: each.name, page: each.id})).concat([
        {name: "Display", page: "display"}, {name: "Display resolution", page: "display"}, {name: "Scale", page: "display"}, {name: "Brightness", page: "display"}, {name: "Night light", page: "display"}, {name: "Volume", page: "sound"}, {name: "Microphone", page: "sound"},
        {name: "Do not disturb", page: "notifications"}, {name: "Screen and sleep", page: "power"}, {name: "Time zone", page: "time"}, {name: "24-hour clock", page: "time"},
        {name: "Multitasking", kde: "kcm_kwin_virtualdesktops"}, {name: "About", page: "about"}, {name: "Rename this PC", page: "about"}, {name: "Device specifications", page: "about"},
        {name: "Storage", page: "storage"}, {name: "Disk space", page: "storage"}, {name: "Temporary files", page: "tempfiles"}, {name: "Empty Recycle Bin", page: "tempfiles"},
        {name: "Choose your mode (light or dark)", page: "colors"}, {name: "Accent color", page: "colors"}, {name: "Taskbar buttons", page: "taskbar"}, {name: "Taskbar alignment", page: "taskbar"}, {name: "Hide the taskbar", page: "taskbar"}, {name: "Start menu", page: "start"}, {name: "Bluetooth", page: "bluetooth"},
        {name: "Show more options in right-click menus", page: "personalization"}, {name: "File name extensions", page: "personalization"},
        {name: "Hidden files", page: "personalization"}, {name: "Background", page: "background"}, {name: "Wallpaper", page: "background"},
        {name: "Lock screen", kde: "kcm_screenlocker"}, {name: "Fonts", kde: "kcm_fonts"}, {name: "Mouse", page: "mouse"}, {name: "Pointer speed", page: "mouse"}, {name: "Text size", page: "textsize"},
        {name: "Keyboard", page: "keyboard"}, {name: "Printers", kde: "kcm_printer_manager"}, {name: "Default apps", kde: "kcm_componentchooser"},
        {name: "Check for updates", page: "updates"}, {name: "Pause updates", page: "updates"}, {name: "Install updates automatically", page: "updates"}, {name: "Update history", page: "updatehistory"}])
    readonly property var found: input.text.trim() ? places.filter(each => each.name.toLowerCase().includes(input.text.trim().toLowerCase())).filter((each, index, all) => all.findIndex(other => other.name === each.name) === index).slice(0, 8) : []
    function choose(place) {
        input.text = "";
        input.focus = false;
        if (place.kde) app.settings.openKde(place.kde); else app.go(place.page);
    }

    Rectangle {
        anchors.fill: parent
        radius: 4
        clip: true
        color: input.activeFocus ? app.look.link : app.look.field
        Rectangle {
            width: parent.width; height: parent.height - (input.activeFocus ? 2 : 0)
            radius: 4
            color: input.activeFocus ? app.look.fieldInUse : "transparent"
            border.color: app.look.fieldEdge
        }
    }
    Glyph { x: 12; y: 8; name: "search"; colour: app.look.soft }
    TextInput {
        id: input
        x: 40; width: parent.width - 52; height: parent.height
        verticalAlignment: Text.AlignVCenter
        font.family: app.look.family; font.pixelSize: app.look.px(14)
        color: app.look.text
        selectionColor: app.look.accent
        selectByMouse: true
        clip: true
        Keys.onReturnPressed: if (search.found.length) search.choose(search.found[0])
        Keys.onEscapePressed: { text = ""; focus = false; }
        Words { visible: !input.text; height: parent.height; text: "Find a setting"; color: app.look.soft }
    }
    Popup {
        visible: input.activeFocus && search.found.length > 0
        y: search.height + 4; width: search.width; padding: 4
        closePolicy: Popup.NoAutoClose
        background: Rectangle { color: app.look.menu; border.color: app.look.menuEdge; radius: 8 }
        contentItem: Column {
            Repeater {
                model: search.found
                Rectangle {
                    id: result
                    required property var modelData
                    width: search.width - 8; height: 36; radius: 4
                    color: pick.containsMouse ? app.look.hover : "transparent"
                    Glyph { x: 12; y: 10; name: result.modelData.kde ? "open-out" : "chevron-right"; colour: app.look.soft }
                    Words { x: 40; width: parent.width - 52; height: parent.height; text: result.modelData.name }
                    MouseArea { id: pick; anchors.fill: parent; hoverEnabled: true; onClicked: search.choose(result.modelData) }
                }
            }
        }
    }
}

import QtQuick

// Typing a new name over an old one. Set x, y and width where the name is.
Rectangle {
    id: box
    property bool centred: false
    readonly property string path: app.tab.renaming
    visible: path !== ""
    height: 20
    color: app.look.dark ? "#1f1f1f" : "#ffffff"
    border.color: app.look.accent
    z: 5
    onPathChanged: if (path) begin()
    Component.onCompleted: if (path) begin()
    function begin() {
        const name = path.slice(path.lastIndexOf("/") + 1), dot = name.lastIndexOf(".");
        edit.text = name;
        edit.forceActiveFocus();
        edit.select(0, dot > 0 && !app.explorer.isFolder(path) ? dot : name.length);
    }
    // Keeps going if the name can't be used, unless the click was elsewhere.
    function finish(stay) {
        const old = path;
        if (!old) return;
        app.tab.renaming = "";
        if (!app.commands.act.rename(old, edit.text) && stay) { app.tab.renaming = old; return; }
        if (stay) app.focusFiles();
    }
    TextInput {
        id: edit
        anchors { fill: parent; leftMargin: 3; rightMargin: 3 }
        verticalAlignment: TextInput.AlignVCenter
        horizontalAlignment: box.centred ? TextInput.AlignHCenter : TextInput.AlignLeft
        clip: true
        selectByMouse: true
        color: app.look.text
        selectionColor: app.look.accent
        selectedTextColor: app.look.dark ? "#000000" : "#ffffff"
        font { family: app.look.family; pixelSize: app.look.px(12) }
        // Not onAccepted: the key would go on to the list, and open the file.
        Keys.onReturnPressed: box.finish(true)
        Keys.onEnterPressed: box.finish(true)
        onActiveFocusChanged: if (!activeFocus && app.active) box.finish(false)
        Keys.onEscapePressed: { app.tab.renaming = ""; app.focusFiles(); }
    }
}

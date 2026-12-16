import QtQuick

// Back, forward, up and refresh, the address, and the search box.
Rectangle {
    id: bar
    height: 48
    color: app.look.bar
    function editAddress() { address.edit(); }
    function editSearch() { search.forceActiveFocus(); search.selectAll(); }

    Repeater {
        model: [
            {glyph: "back", tip: "Back (Alt+Left)", on: app.tab.canBack, run: () => app.tab.back()},
            {glyph: "forward", tip: "Forward (Alt+Right)", on: app.tab.canForward, run: () => app.tab.forward()},
            {glyph: "up", tip: "Up (Alt+Up)", on: app.tab.canUp, run: () => app.tab.up()},
            {glyph: "refresh", tip: "Refresh (F5)", on: true, run: () => app.tab.refresh()},
        ]
        FlatButton {
            required property var modelData
            required property int index
            x: 10 + index * 48; y: 8
            glyph: modelData.glyph; tip: modelData.tip; two: false
            enabled: modelData.on
            onClicked: modelData.run()
        }
    }

    Field {
        id: address
        x: 202; y: 8
        width: searchBox.x - x - 8
        inUse: typing.activeFocus
        function edit() {
            typing.text = app.tab.location === "home" ? "Home" : app.tab.location === "pc" ? "This PC" : app.tab.location;
            typing.visible = true;
            typing.forceActiveFocus();
            typing.selectAll();
        }
        MouseArea { anchors.fill: parent; onClicked: address.edit() }
        Row {
            id: steps
            visible: !typing.visible
            x: Math.min(4, address.width - width - 12)
            height: parent.height
            Item {
                width: 34; height: 32
                Glyph { anchors.centerIn: parent; name: app.tab.searching ? "search" : app.tab.location === "home" ? "home" : app.tab.location === "pc" ? "computer" : "folder" }
            }
            Item { width: 24; height: 32; Glyph { anchors.centerIn: parent; name: "chevron-right"; side: 12 } }
            Repeater {
                model: app.tab.steps
                Row {
                    id: step
                    required property var modelData
                    required property int index
                    height: 32
                    FlatButton {
                        y: 2; height: 28
                        implicitWidth: name.implicitWidth + 16
                        onClicked: app.tab.go(step.modelData.place)
                        on: drop.over
                        DropSpot { id: drop; anchors.fill: parent; target: step.modelData.place }
                        Words { id: name; anchors.centerIn: parent; text: step.modelData.name; font.pixelSize: app.look.px(14) }
                    }
                    Item {
                        visible: step.index < app.tab.steps.length - 1 || !app.tab.searching
                        width: 24; height: 32
                        Glyph { anchors.centerIn: parent; name: "chevron-right"; side: 12 }
                    }
                }
            }
        }
        TextInput {
            id: typing
            visible: false
            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            color: app.look.text
            selectionColor: app.look.accent
            font { family: app.look.family; pixelSize: app.look.px(14) }
            onActiveFocusChanged: if (!activeFocus) visible = false
            onAccepted: {
                if (app.tab.typed(text)) app.focusFiles();
                else app.say(`File Explorer can't find "${text}". Check the spelling and try again.`);
            }
            Keys.onEscapePressed: app.focusFiles()
        }
    }

    Field {
        id: searchBox
        width: Math.max(160, Math.min(257, bar.width * 0.23))
        x: bar.width - width - 12; y: 8
        inUse: search.activeFocus
        TextInput {
            id: search
            anchors { fill: parent; leftMargin: 11; rightMargin: 64 }
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            color: app.look.text
            selectionColor: app.look.accent
            font { family: app.look.family; pixelSize: app.look.px(14) }
            onAccepted: app.tab.find(text)
            onTextEdited: later.restart()
            Keys.onEscapePressed: { clear(); app.tab.find(""); app.focusFiles(); }
            Timer { id: later; interval: 400; onTriggered: app.tab.find(search.text) }
            // Other tabs and folders have their own search.
            Connections { target: app.tab; function onMoved() { if (!search.activeFocus || !app.tab.searching && !later.running) search.text = app.tab.searching; } }
            Connections { target: app.explorer; function onTabsChanged() { later.stop(); search.text = app.tab.searching; } }
        }
        Words { x: 12; width: parent.width - 44; height: parent.height; visible: !search.text; color: app.look.soft; font.pixelSize: app.look.px(14); text: "Search " + app.tab.name }
        FlatButton {
            visible: search.text !== ""
            x: parent.width - 62; y: 4; width: 26; height: 24
            glyph: "close"; two: false
            onClicked: { search.clear(); app.tab.find(""); }
        }
        Glyph { x: parent.width - 27; y: 8; name: "search"; side: 15 }
    }
}

import QtQuick

// New, cut, copy and the other buttons. Commands.qml has what they do.
Rectangle {
    id: bar
    height: 46
    color: app.look.page
    readonly property var go: app.commands

    Row {
        x: 8; y: 8
        FlatButton { id: create; glyph: "new"; label: "New"; arrow: true; width: 82; enabled: bar.go.writes; onClicked: app.openMenuAt(create, bar.go.newMenu(false), 245) }
        Divider { }
        Repeater {
            model: [["cut", "Cut (Ctrl+X)", () => bar.go.cut()], ["copy", "Copy (Ctrl+C)", () => bar.go.copy()], ["paste", "Paste (Ctrl+V)", () => bar.go.paste()],
                    ["rename", "Rename (F2)", () => bar.go.rename()], ["share", "Share", () => app.say("Sharing isn't ready yet.")], ["delete", "Delete (Delete)", () => bar.go.remove()]]
            Item {
                id: slot
                required property var modelData
                width: 48; height: 32
                FlatButton {
                    anchors.centerIn: parent
                    glyph: slot.modelData[0]; tip: slot.modelData[1]
                    enabled: glyph === "paste" ? bar.go.writes && bar.go.act.canPaste : bar.go.chosen && (glyph !== "rename" || app.tab.model.selectedCount === 1 && !app.tab.inBin)
                    onClicked: slot.modelData[2]()
                }
            }
        }
        Divider { }
        FlatButton { id: sort; glyph: "sort"; label: "Sort"; arrow: true; width: 88; enabled: app.folder; onClicked: app.openMenuAt(sort, bar.go.sortMenu(), 160) }
        FlatButton { id: view; glyph: "view-" + app.tab.view; label: "View"; arrow: true; width: 88; two: false; onClicked: app.openMenuAt(view, bar.go.showMenu(), 276) }
        Divider { }
        FlatButton { id: more; glyph: "more"; two: false; tip: "See more"; onClicked: app.openMenuAt(more, bar.go.moreMenu(), 210) }
    }
    FlatButton {
        x: bar.width - width - 12; y: 8
        // Only the icon when the window is too narrow for both.
        visible: bar.width > 684
        width: label ? 88 : 36
        glyph: "details-pane"; label: bar.width > 740 ? "Details" : ""; tip: label ? "" : "Details"
        onClicked: app.say("The details panel isn't ready yet.")
    }
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: app.look.line }
}

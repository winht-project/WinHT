import QtQuick

// Updates > Update history: each change to the installed software, newest first, from dnf's own record.
Page {
    id: history
    readonly property var info: app.settings.updates.info
    Component.onCompleted: app.settings.updates.loadHistory()

    Words {
        visible: history.info.historyBusy && !history.info.history.length
        width: parent.width; height: 40; text: "Reading the update history..."; color: app.look.soft
    }
    Words {
        visible: !history.info.historyBusy && !history.info.history.length
        width: parent.width; height: 40; wrapMode: Text.WordWrap; color: app.look.soft
        text: "No update history was found. It's kept by dnf, so it's empty if nothing was installed with dnf, Discover or pkcon."
    }
    Repeater {
        model: history.info.history.slice(0, 300)
        Card {
            required property var modelData
            glyph: modelData.ok ? "history" : "about"
            title: `${modelData.what}: ${modelData.count}` + (modelData.ok ? "" : " (didn't finish)")
            detail: modelData.when + (modelData.command ? "  ·  " + modelData.command : "")
            kind: "control"
        }
    }
}

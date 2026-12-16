import QtQuick

// System > Storage > Temporary files: each kind with its size and a button to remove it.
Page {
    id: temp
    readonly property var info: app.settings.storage.info
    readonly property var sizes: info.tempText ?? {}
    Component.onCompleted: if (!info.parts?.length) app.settings.storage.refresh()

    Words {
        width: parent.width; height: 48
        text: "Removing these files frees up space. They can't be brought back."
        wrapMode: Text.WordWrap; color: app.look.soft
    }
    Repeater {
        model: [{id: "trash", glyph: "trash", name: "Recycle Bin", detail: "Files you deleted, until the Recycle Bin is emptied"},
                {id: "thumbnails", glyph: "picture", name: "Thumbnails", detail: "Small pictures of your files, made again when they're needed"},
                {id: "flatpak", glyph: "apps", name: "Unused app runtimes", detail: "Flatpak parts that no installed app needs any more"}]
        Card {
            id: kind
            required property var modelData
            visible: modelData.id !== "flatpak" || !!temp.info.flatpak
            glyph: modelData.glyph; title: modelData.name
            detail: (temp.sizes[modelData.id] ? temp.sizes[modelData.id] + "  ·  " : "") + modelData.detail
            kind: "control"
            WinButton {
                y: 18; width: 100
                readonly property bool busy: temp.info.cleaning === kind.modelData.id || (temp.info.busy && !temp.info.parts?.length)
                readonly property bool empty: kind.modelData.id !== "flatpak" && temp.info.temp && !temp.info.temp[kind.modelData.id]
                text: busy ? "Working…" : empty ? "Empty" : "Remove"
                enabled: !busy && !empty
                opacity: enabled ? 1 : 0.5
                onClicked: app.settings.storage.clean(kind.modelData.id)
            }
        }
    }
}

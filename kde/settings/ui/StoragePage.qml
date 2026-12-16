import QtQuick

// System > Storage: how full the system disk is, what fills it, and the other drives.
Page {
    id: storage
    readonly property var info: app.settings.storage.info
    property bool more: false
    Component.onCompleted: app.settings.storage.refresh()
    readonly property var parts: info.parts ?? []
    readonly property var drives: info.drives ?? []

    Words { height: 36; text: "System (" + (drives[0]?.place ?? "/") + ")"; font.weight: Font.DemiBold }
    Item {
        width: parent.width; height: 52
        Words { height: 24; text: storage.info.busy && !storage.info.usedText ? "Calculating…" : (storage.info.usedText ?? "") + " used"; font.weight: Font.DemiBold }
        Words { x: parent.width - width; height: 24; text: (storage.info.freeText ?? "") + " free"; visible: !!storage.info.freeText; color: app.look.soft }
        UsageBar { y: 30; width: parent.width; height: 8; radius: 4; share: storage.info.total ? storage.info.used / storage.info.total : 0 }
    }
    Words {
        height: 30
        text: storage.info.busy ? "Working out what is using space. This can take a minute." : "Showing what fills the system disk. Select a kind of file to see more."
        color: app.look.soft; font.pixelSize: app.look.px(12)
    }
    Repeater {
        model: storage.more ? storage.parts : storage.parts.slice(0, 5)
        StorageRow {
            required property var modelData
            glyph: modelData.glyph; title: modelData.name; size: modelData.sizeText
            share: storage.info.used ? modelData.size / storage.info.used : 0
            opens: modelData.id === "temp" || modelData.id === "apps" || !!modelData.path
            onClicked: modelData.id === "temp" ? app.go("tempfiles") : modelData.id === "apps" ? app.go("apps") : app.settings.storage.open(modelData.path)
        }
    }
    Item {
        visible: storage.parts.length > 5
        width: parent.width; height: 40
        Words {
            x: 12; height: parent.height
            text: storage.more ? "Show fewer categories" : "Show more categories"; color: app.look.link
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: storage.more = !storage.more }
        }
    }

    Words { height: 40; topPadding: 12; text: "Storage management"; font.weight: Font.DemiBold }
    Card { glyph: "trash"; title: "Temporary files"; detail: "Recycle Bin, thumbnails, unused app runtimes"; onClicked: app.go("tempfiles") }
    Card { glyph: "apps"; title: "Installed apps"; detail: "Remove apps you don't use to free up space"; kind: "out"; onClicked: app.settings.openKde("installed") }
    Card {
        glyph: "storage"; title: "Disks & volumes"; detail: "Partitions, formatting and drive health"; kind: "out"
        visible: !!app.settings.storage.partitionManager
        onClicked: app.settings.storage.openTool()
    }

    Words { height: 40; topPadding: 12; text: "Storage used on other drives"; font.weight: Font.DemiBold; visible: storage.drives.length > 1 }
    Repeater {
        model: storage.drives.slice(1)
        StorageRow {
            required property var modelData
            glyph: "storage"; title: modelData.name + " (" + modelData.place + ")"
            size: modelData.usedText + " used of " + modelData.totalText
            share: modelData.used / modelData.total
            onClicked: app.settings.storage.open(modelData.place)
        }
    }
}

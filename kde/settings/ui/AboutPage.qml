import QtQuick

// System > About: this computer, what it's made of, and what runs on it.
Page {
    id: about
    readonly property var info: app.settings.about.info
    Component.onCompleted: app.settings.about.refresh()
    function lines(pairs) { return pairs.filter(each => !!each[1]).map(each => each[0] + "\t" + each[1]).join("\n"); }
    readonly property var device: [["Device name", info.name], ["Processor", info.processor], ["Installed RAM", info.memory], ["Graphics", info.graphics],
                                   ["Device ID", info.deviceId], ["System type", info.systemType], ["Pen and touch", info.touch]]
    readonly property var system: [["Edition", info.edition], ["Version", info.version], ["Installed on", info.installed], ["Kernel", info.build], ["Desktop", info.plasma]]

    // This computer's picture and name, and Rename this PC.
    Rectangle {
        width: parent.width; height: 108; radius: 4
        color: app.look.card; border.color: app.look.cardEdge
        Rectangle {
            x: 20; y: 20; width: 120; height: 68; radius: 4
            color: app.look.wallpaper
            border.color: app.look.dark ? "#000000" : "#1a1a1a"; border.width: 3
            clip: true
            Image {
                anchors.fill: parent; anchors.margins: 3
                visible: !!app.settings.background.current
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize: Qt.size(240, 136)
                source: app.settings.background.current ? "file://" + encodeURI(app.settings.background.current) : ""
            }
        }
        Column {
            x: 160; y: (parent.height - height) / 2; width: parent.width - x - renameButton.width - 40
            Words { width: parent.width; text: about.info.name ?? ""; font.pixelSize: app.look.px(20); font.weight: Font.DemiBold }
            Words { width: parent.width; text: about.info.model || ""; visible: !!about.info.model; color: app.look.soft }
        }
        WinButton { id: renameButton; x: parent.width - width - 20; y: (parent.height - height) / 2; width: 140; text: "Rename this PC"; onClicked: app.renamePc() }
    }

    Expander {
        glyph: "about"; title: "Device specifications"
        control: WinButton { y: 18; width: 80; text: "Copy"; onClicked: app.settings.about.copy(about.lines(about.device)) }
        Repeater { model: about.device; FactRow { required property var modelData; name: modelData[0]; value: modelData[1] ?? "" } }
        Row {
            x: 59; height: 40; spacing: 24
            Words { height: parent.height; text: "Related links"; color: app.look.soft }
            Repeater {
                model: [["Device information", "kcm_about-distro"], ["Remote Desktop", "kcm_krdpserver"], ["Energy information", "kcm_energyinfo"]]
                Words {
                    required property var modelData
                    height: parent.height; text: modelData[0]; color: app.look.link
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: app.settings.openKde(modelData[1]) }
                }
            }
        }
    }
    Expander {
        glyph: "computer"; title: "System specifications"
        control: WinButton { y: 18; width: 80; text: "Copy"; onClicked: app.settings.about.copy(about.lines(about.system)) }
        Repeater { model: about.system; FactRow { required property var modelData; name: modelData[0]; value: modelData[1] ?? "" } }
    }

    Words { height: 40; topPadding: 12; text: "Related"; font.weight: Font.DemiBold }
    Card { glyph: "storage"; title: "Storage"; detail: "Storage space, drives, cleaning up temporary files"; onClicked: app.go("storage") }
    Card { glyph: "gear"; title: "Remote Desktop"; detail: "Control this device from another device"; kind: "out"; onClicked: app.settings.openKde("kcm_krdpserver") }
    Card { glyph: "about"; title: "Device information"; detail: "Memory, graphics, firmware and every part of this device"; kind: "out"; onClicked: app.settings.openKde("kcm_about-distro") }
}

import QtQuick

// Bluetooth & devices > Keyboard: key repeat, and the layouts you type with.
Page {
    id: keys
    readonly property var info: app.settings.keyboard.info

    Words { height: 40; text: "Character repeat"; font.weight: Font.DemiBold }
    Card {
        glyph: "keyboard"; title: "Repeat delay"; detail: "How long to hold a key before it repeats"; kind: "control"
        Row {
            height: parent.height; spacing: 12
            Words { height: parent.height; text: "Long"; color: app.look.soft; font.pixelSize: app.look.px(12) }
            // Windows puts short on the right; KDE counts milliseconds.
            WinSlider {
                width: 200; from: 0; to: 3
                current: Math.round(3 - ((keys.info.delay ?? 600) - 250) / 250)
                onMoved2: step => app.settings.keyboard.setDelay(250 + (3 - step) * 250)
            }
            Words { height: parent.height; text: "Short"; color: app.look.soft; font.pixelSize: app.look.px(12) }
        }
    }
    Card {
        glyph: "keyboard"; title: "Repeat rate"; detail: "How fast a held key repeats"; kind: "control"
        Row {
            height: parent.height; spacing: 12
            Words { height: parent.height; text: "Slow"; color: app.look.soft; font.pixelSize: app.look.px(12) }
            WinSlider {
                width: 200; from: 2; to: 50
                current: keys.info.rate ?? 25
                onMoved2: rate => app.settings.keyboard.setRate(rate)
            }
            Words { height: parent.height; text: "Fast"; color: app.look.soft; font.pixelSize: app.look.px(12) }
        }
    }

    Words { height: 40; topPadding: 12; text: "Keyboard layouts"; font.weight: Font.DemiBold }
    Repeater {
        model: keys.info.layouts ?? []
        Card { required property string modelData; glyph: "keyboard"; title: modelData; kind: "control" }
    }
    Card { glyph: "gear"; title: "Add or remove layouts"; detail: "And the shortcut for switching between them"; kind: "out"; onClicked: app.settings.openKde("kcm_keyboard") }
    Card { glyph: "gear"; title: "Keyboard shortcuts"; kind: "out"; onClicked: app.settings.openKde("kcm_keys") }
}

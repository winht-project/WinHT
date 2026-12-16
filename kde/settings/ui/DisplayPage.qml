import QtQuick

// System > Display: brightness, night light, scale, resolution and orientation, through KScreen and KWin.
Page {
    id: display
    readonly property var screens: app.settings.display.screenList
    property int chosen: 0
    readonly property var screen: screens[Math.min(chosen, screens.length - 1)] ?? null
    Component.onCompleted: app.settings.display.refresh()


    Words { visible: !display.screen; height: 40; text: "Looking for displays..."; color: app.look.soft }
    Card {
        visible: display.screens.length > 1
        glyph: "display"; title: "Display"; detail: "Choose which display to change"; kind: "control"
        Choice {
            width: 220
            options: display.screens.map((each, index) => [index, each.name])
            value: display.chosen
            onPicked: index => display.chosen = index
        }
    }

    Words { visible: !!display.screen; height: 40; topPadding: 12; text: "Brightness & color"; font.weight: Font.DemiBold }
    Card {
        visible: !!display.screen
        glyph: "brightness"; title: "Brightness"; detail: "Adjust the brightness of the built-in display"; kind: "control"
        Row {
            height: parent.height; spacing: 12
            Glyph { y: (parent.height - height) / 2; name: "brightness"; side: 16 }
            WinSlider {
                width: 200
                current: display.screen?.brightness ?? 100
                onMoved2: percent => app.settings.display.setBrightness(display.screen.name, percent)
            }
        }
    }
    Card {
        visible: !!display.screen
        glyph: "moon"; title: "Night light"; detail: "Use warmer colors to help block blue light"; kind: "control"
        Switch { checked: app.settings.display.nightLight; onToggled: on => app.settings.display.setNightLight(on) }
    }

    Words { visible: !!display.screen; height: 40; topPadding: 12; text: "Scale & layout"; font.weight: Font.DemiBold }
    Card {
        visible: !!display.screen
        glyph: "scale"; title: "Scale"; detail: "Change the size of text, apps, and other items"; kind: "control"
        Choice {
            width: 200
            options: app.settings.display.scales.map(each => [each, Math.round(each * 100) + "%" + (each === 1 ? " (Recommended)" : "")])
            value: display.screen?.scale ?? 1
            onPicked: scale => app.settings.display.setScale(display.screen.name, scale)
        }
    }
    Card {
        visible: !!display.screen
        glyph: "resolution"; title: "Display resolution"; detail: "Adjust the resolution to fit your connected display"; kind: "control"
        Choice {
            width: 270
            options: (display.screen?.modes ?? []).map(each => [each.id, each.label])
            value: display.screen?.mode ?? ""
            onPicked: mode => {
                const name = display.screen.name, before = display.screen.mode;
                app.tryOut(() => app.settings.display.setMode(name, mode), () => app.settings.display.setMode(name, before));
            }
        }
    }
    Card {
        visible: !!display.screen
        glyph: "rotate"; title: "Display orientation"; kind: "control"
        Choice {
            width: 200
            options: [[1, "Landscape"], [2, "Portrait"], [4, "Landscape (flipped)"], [8, "Portrait (flipped)"]]
            value: display.screen?.rotation ?? 1
            onPicked: turn => {
                const name = display.screen.name, before = display.screen.rotation;
                app.tryOut(() => app.settings.display.setRotation(name, turn), () => app.settings.display.setRotation(name, before));
            }
        }
    }

    Words { height: 40; topPadding: 12; text: "More from KDE"; font.weight: Font.DemiBold }
    Card { glyph: "display"; title: "Advanced display"; detail: "Refresh rate, position of each display, HDR"; kind: "out"; onClicked: app.settings.openKde("kcm_kscreen") }
    Card { glyph: "moon"; title: "Night light schedule"; detail: "When night light turns on, and how warm it is"; kind: "out"; onClicked: app.settings.openKde("kcm_nightlight") }
}

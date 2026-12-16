import QtQuick

// Bluetooth & devices > Mouse: the same choices as Windows, applied to every mouse at once.
Page {
    id: mouse
    readonly property var info: app.settings.mouse.info
    Component.onCompleted: app.settings.mouse.read()

    Words { visible: !mouse.info.found; height: 40; text: "No mouse was found."; color: app.look.soft }
    Card {
        visible: mouse.info.found ?? false
        glyph: "mouse"; title: "Primary mouse button"; kind: "control"
        Choice {
            width: 140
            options: [[false, "Left"], [true, "Right"]]
            value: mouse.info.leftHanded ?? false
            onPicked: right => app.settings.mouse.setLeftHanded(right)
        }
    }
    Card {
        visible: mouse.info.found ?? false
        glyph: "mouse"; title: "Mouse pointer speed"; kind: "control"
        // Windows' 1 to 20, with 10 in the middle; KDE's acceleration runs from -1 to 1.
        WinSlider {
            width: 220; from: 1; to: 20
            current: Math.round((mouse.info.speed ?? 0) * 10 + 10)
            onMoved2: value => app.settings.mouse.setSpeed((value - 10) / 10)
        }
    }

    Words { visible: mouse.info.found ?? false; height: 40; topPadding: 12; text: "Scrolling"; font.weight: Font.DemiBold }
    Card {
        visible: mouse.info.found ?? false
        glyph: "mouse"; title: "Lines to scroll at a time"; kind: "control"
        WinSlider {
            width: 220; from: 1; to: 30
            current: Math.round((mouse.info.scroll ?? 1) * 3)
            onMoved2: lines => app.settings.mouse.setScroll(lines / 3)
        }
    }
    Card {
        visible: mouse.info.found ?? false
        glyph: "mouse"; title: "Scrolling direction"; kind: "control"
        Choice {
            width: 220
            options: [[false, "Down motion scrolls down"], [true, "Down motion scrolls up"]]
            value: mouse.info.natural ?? false
            onPicked: natural => app.settings.mouse.setNatural(natural)
        }
    }

    Words { visible: mouse.info.touchpad ?? false; height: 40; topPadding: 12; text: "Touchpad"; font.weight: Font.DemiBold }
    Card {
        visible: mouse.info.touchpad ?? false
        glyph: "mouse"; title: "Tap with a single finger to single-click"; kind: "control"
        Switch { checked: !!mouse.info.tap; onToggled: on => app.settings.mouse.setTap(on) }
    }
    Card {
        visible: mouse.info.touchpad ?? false
        glyph: "mouse"; title: "Scrolling direction"; detail: "On the touchpad"; kind: "control"
        Choice {
            width: 220
            options: [[true, "Down motion scrolls up"], [false, "Down motion scrolls down"]]
            value: mouse.info.padNatural ?? true
            onPicked: natural => app.settings.mouse.setPadNatural(natural)
        }
    }

    Words { height: 40; topPadding: 12; text: "More from KDE"; font.weight: Font.DemiBold }
    Card { glyph: "gear"; title: "Additional mouse settings"; detail: "Acceleration profile, middle-click, each device on its own"; kind: "out"; onClicked: app.settings.openKde("kcm_mouse") }
    Card { glyph: "gear"; title: "Touchpad settings"; kind: "out"; visible: mouse.info.touchpad ?? false; onClicked: app.settings.openKde("kcm_touchpad") }
}

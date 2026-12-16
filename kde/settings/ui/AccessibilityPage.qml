import QtQuick

// Accessibility: the settings Windows puts first, through KDE's own.
Page {
    id: access
    readonly property var info: app.settings.access.info

    Words { height: 40; text: "Vision"; font.weight: Font.DemiBold }
    Card {
        glyph: "display"; title: "Animation effects"; detail: "Windows and menus open and close with movement"; kind: "control"
        Switch { checked: access.info.animations ?? true; onToggled: on => app.settings.access.setAnimations(on) }
    }
    Card {
        glyph: "scale"; title: "Mouse pointer size"; kind: "control"
        Choice {
            width: 160
            options: [[24, "Normal"], [32, "Large"], [48, "Larger"], [64, "Largest"]]
            value: access.info.cursor ?? 24
            onPicked: size => app.settings.access.setCursor(size)
        }
    }
    Card { glyph: "scale"; title: "Text size"; detail: "Make text bigger across apps"; onClicked: app.go("textsize") }

    Words { height: 40; topPadding: 12; text: "Hearing and interaction"; font.weight: Font.DemiBold }
    Card {
        glyph: "sound"; title: "Narrator"; detail: "A screen reader (Orca) that reads out what's on screen"; kind: "control"
        Switch { checked: !!access.info.reader; onToggled: on => app.settings.access.setReader(on) }
    }
    Card {
        glyph: "menu"; title: "Sticky keys"; detail: "Press keys for shortcuts one at a time"; kind: "control"
        Switch { checked: !!access.info.sticky; onToggled: on => app.settings.access.setSticky(on) }
    }

    Words { height: 40; topPadding: 12; text: "More from KDE"; font.weight: Font.DemiBold }
    Card { glyph: "gear"; title: "More accessibility settings"; detail: "Bell, modifier keys, mouse keys, shake to find the pointer"; kind: "out"; onClicked: app.settings.openKde("kcm_access") }
}

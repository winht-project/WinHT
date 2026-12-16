import QtQuick

// Personalization > Start: the WinHT Start menu's own settings.
Page {
    Card {
        glyph: "menu"; title: "All apps"; detail: "How the list of all apps is laid out"; kind: "control"
        Choice {
            width: 170
            options: [[false, "Category"], [true, "Name"]]
            value: app.settings.startMenu.allByName
            onPicked: byName => app.settings.startMenu.setAllByName(byName)
        }
    }
    Card {
        glyph: "menu"; title: "Pinned apps"; detail: "Right-click an app in Start to pin or unpin it, or drag it to a new place"; kind: "control"
    }
    Card { glyph: "gear"; title: "Default apps"; detail: "Your web browser, mail, and file manager"; kind: "out"; onClicked: app.settings.openKde("kcm_componentchooser") }
}

import QtQuick

// Personalization: what WinHT itself can change, then KDE's pages for the rest.
Page {
    readonly property var prefs: app.settings.prefs

    Card { glyph: "picture"; title: "Background"; detail: "Background image, color, slideshow"; onClicked: app.go("background") }
    Card { glyph: "palette"; title: "Colors"; detail: "Accent color, light or dark mode"; onClicked: app.go("colors") }
    Card { glyph: "menu"; title: "Start"; detail: "Pinned apps, how all apps are listed"; onClicked: app.go("start") }
    Card { glyph: "taskbar"; title: "Taskbar"; detail: "Taskbar buttons, alignment, hiding"; onClicked: app.go("taskbar") }
    Card {
        glyph: "menu"; title: "Show all options in right-click menus"; detail: "Skip \"Show more options\" and open the full menu straight away"; kind: "control"
        Switch { checked: !!prefs["menus/full_menus"]; onToggled: on => app.settings.setPref("menus/full_menus", on) }
    }
    Card {
        glyph: "picture"; title: "Show shadows under desktop icon labels"; detail: "Without them, labels turn black or white to suit the background"; kind: "control"
        Switch { checked: !!prefs["desktop/label_shadows"]; onToggled: on => app.settings.setPref("desktop/label_shadows", on) }
    }

    Words { height: 40; topPadding: 12; text: "File Explorer"; font.weight: Font.DemiBold }
    Card {
        glyph: "folder-line"; title: "Show file name extensions"; detail: "Such as .txt or .png at the end of file names"; kind: "control"
        Switch { checked: !!prefs["explorer/extensions"]; onToggled: on => app.settings.setPref("explorer/extensions", on) }
    }
    Card {
        glyph: "folder-line"; title: "Show hidden files and folders"; detail: "Files whose names start with a dot"; kind: "control"
        Switch { checked: !!prefs["explorer/hidden"]; onToggled: on => app.settings.setPref("explorer/hidden", on) }
    }
    Card {
        glyph: "folder-line"; title: "Show the full path in the title bar"; kind: "control"
        Switch { checked: !!prefs["explorer/full_path"]; onToggled: on => app.settings.setPref("explorer/full_path", on) }
    }

    Words { height: 40; topPadding: 12; text: "More from KDE"; font.weight: Font.DemiBold }
    Card { glyph: "power"; title: "Lock screen"; detail: "Lock screen picture, when the screen locks"; kind: "out"; onClicked: app.settings.openKde("kcm_screenlocker") }
    Card { glyph: "about"; title: "Fonts"; detail: "Install and manage fonts"; kind: "out"; onClicked: app.settings.openKde("kcm_fonts") }
}

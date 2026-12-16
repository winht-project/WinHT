import QtQuick

// System: this computer, then each part of it. Display, Sound,
// Notifications, Power, Storage and About are WinHT's own; Multitasking opens KDE's page for now.
Page {
    ComputerHeader { }
    Card { glyph: "display"; title: "Display"; detail: "Monitors, brightness, night light, display profile"; onClicked: app.go("display") }
    Card { glyph: "sound"; title: "Sound"; detail: "Volume levels, output, input, sound devices"; onClicked: app.go("sound") }
    Card { glyph: "bell"; title: "Notifications"; detail: "Alerts from apps and system, do not disturb"; onClicked: app.go("notifications") }
    Card { glyph: "power"; title: "Power"; detail: "Screen and sleep, power mode, energy saver"; onClicked: app.go("power") }
    Card { glyph: "storage"; title: "Storage"; detail: "Storage space, drives, cleaning up temporary files"; onClicked: app.go("storage") }
    Card { glyph: "multitask"; title: "Multitasking"; detail: "Snap windows, desktops, task switching"; kind: "out"; onClicked: app.settings.openKde("kcm_kwin_virtualdesktops") }
    Card { glyph: "about"; title: "About"; detail: "Device specifications, rename PC, system specifications"; onClicked: app.go("about") }
}

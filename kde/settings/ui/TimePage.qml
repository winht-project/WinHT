import QtQuick

// Time & language: time zone and network time through timedatectl, and the taskbar clock.
Page {
    id: time
    readonly property var info: app.settings.clock.info
    property date now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: time.now = new Date() }

    Item {
        width: parent.width; height: 80
        Words {
            y: 8; height: 40; font.pixelSize: app.look.px(28); font.weight: Font.DemiBold
            text: Qt.formatTime(time.now, time.info.hours24 ? "HH:mm" : "h:mm AP")
        }
        Words { y: 48; height: 20; color: app.look.soft; text: Qt.formatDate(time.now, "dddd, d MMMM yyyy") + (time.info.zone ? "  ·  " + time.info.zone.replace(/_/g, " ") : "") }
    }
    Words { height: 40; text: "Date & time"; font.weight: Font.DemiBold }
    Card {
        glyph: "clock"; title: "Set time automatically"; kind: "control"
        Switch { checked: !!time.info.automatic; onToggled: on => app.settings.clock.setAutomatic(on) }
    }
    Card {
        glyph: "about"; title: "Time zone"; kind: "control"
        Choice {
            width: 300
            options: (time.info.zones ?? []).map(zone => [zone, zone.replace(/_/g, " ")])
            value: time.info.zone
            onPicked: zone => app.settings.clock.setZone(zone)
        }
    }
    Card {
        glyph: "clock"; title: "Use 24-hour time"; detail: "In the taskbar's clock"; kind: "control"
        Switch { checked: !!time.info.hours24; onToggled: on => app.settings.clock.setHours24(on) }
    }
    Card {
        glyph: "clock"; title: "Show seconds in the taskbar's clock"; kind: "control"
        Switch { checked: !!time.info.seconds; onToggled: on => app.settings.clock.setSeconds(on) }
    }

    Words { height: 40; topPadding: 12; text: "More from KDE"; font.weight: Font.DemiBold }
    Card { glyph: "about"; title: "Language & region"; detail: "Display language, formats for dates, numbers and money"; kind: "out"; onClicked: app.settings.openKde("kcm_regionandlang") }
    Card { glyph: "keyboard"; title: "Keyboard"; detail: "Layouts, key repeat"; onClicked: app.go("keyboard") }
    Card { glyph: "clock"; title: "Set the date and time manually"; kind: "out"; onClicked: app.settings.openKde("kcm_clock") }
}

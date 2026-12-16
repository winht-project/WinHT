import QtQuick

// Personalization > Taskbar: its buttons, where they sit, and whether it hides.
Page {
    id: bar
    readonly property var info: app.settings.taskbar.info

    Words { height: 40; text: "Taskbar items"; font.weight: Font.DemiBold }
    Card {
        glyph: "taskbar"; title: "Taskbar buttons"; detail: "Show only icons, which combine an app's windows, or icons with names"; kind: "control"
        Choice {
            width: 170
            options: [[true, "Icons only"], [false, "Icons and names"]]
            value: app.settings.taskbarIcons
            onPicked: icons => app.settings.setTaskbarIcons(icons)
        }
    }
    Card {
        glyph: "bell"; title: "Show badges on taskbar apps"; detail: "Such as how many unread messages an app has"; kind: "control"
        Switch { checked: app.settings.notices.info.badges ?? true; onToggled: on => app.settings.notices.setBadges(on) }
    }

    Words { height: 40; topPadding: 12; text: "Taskbar behaviors"; font.weight: Font.DemiBold }
    Card {
        glyph: "taskbar"; title: "Taskbar alignment"; detail: "Where Start and your apps sit"; kind: "control"
        enabled: bar.info.found ?? false
        Choice {
            width: 140
            options: [[true, "Center"], [false, "Left"]]
            value: bar.info.center ?? false
            onPicked: center => app.settings.taskbar.setCenter(center)
        }
    }
    Card {
        glyph: "taskbar"; title: "Automatically hide the taskbar"; kind: "control"
        enabled: bar.info.found ?? false
        Switch { checked: !!bar.info.autohide; onToggled: on => app.settings.taskbar.setAutohide(on) }
    }
    Card {
        glyph: "clock"; title: "Show seconds in the clock"; kind: "control"
        Switch { checked: !!app.settings.clock.info.seconds; onToggled: on => app.settings.clock.setSeconds(on) }
    }

    Words { height: 40; topPadding: 12; text: "More from KDE"; font.weight: Font.DemiBold }
    Card { glyph: "gear"; title: "Edit the taskbar"; detail: "Add, move or remove items, change its height"; kind: "out"; onClicked: app.settings.editPanel() }
}

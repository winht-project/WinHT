import QtQuick

// System > Notifications: do not disturb and how notifications show, from Plasma's own settings.
Page {
    id: notices
    readonly property var info: app.settings.notices.info

    Card {
        glyph: "bell"; title: "Do not disturb"; detail: "Notifications will go straight to the notification center"; kind: "control"
        Switch { checked: !!notices.info.quiet; onToggled: on => app.settings.notices.setQuiet(on) }
    }
    Card {
        glyph: "sound"; title: "Play sounds with notifications"; kind: "control"
        Switch { checked: notices.info.sounds ?? true; onToggled: on => app.settings.notices.setSounds(on) }
    }
    Card {
        glyph: "bell"; title: "Show low-priority notifications"; detail: "Such as finished downloads, as pop-ups and not only in the notification center"; kind: "control"
        Switch { checked: notices.info.lowPriority ?? true; onToggled: on => app.settings.notices.setLowPriority(on) }
    }
    Card {
        glyph: "display"; title: "Show urgent notifications over full-screen apps"; kind: "control"
        Switch { checked: notices.info.critical ?? true; onToggled: on => app.settings.notices.setCritical(on) }
    }
    Card {
        glyph: "taskbar"; title: "Show badges on taskbar apps"; detail: "Such as how many unread messages an app has"; kind: "control"
        Switch { checked: notices.info.badges ?? true; onToggled: on => app.settings.notices.setBadges(on) }
    }

    Words { height: 40; topPadding: 12; text: "More from KDE"; font.weight: Font.DemiBold }
    Card { glyph: "bell"; title: "Notifications from apps"; detail: "Choose which apps can send notifications, and how"; kind: "out"; onClicked: app.settings.openKde("kcm_notifications") }
}

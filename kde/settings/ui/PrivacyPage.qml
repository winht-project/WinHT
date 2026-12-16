import QtQuick

// Privacy & security: the screen lock, recent files, and file search.
Page {
    id: privacy
    readonly property var info: app.settings.privacy.info

    Words { height: 40; text: "Security"; font.weight: Font.DemiBold }
    Card {
        glyph: "power"; title: "Lock the screen automatically"; detail: "After this long without use"; kind: "control"
        Choice {
            width: 160
            options: app.settings.privacy.minutes.map(minutes => [minutes, minutes === 0 ? "Never" : minutes === 60 ? "1 hour" : minutes === 1 ? "1 minute" : `${minutes} minutes`])
            value: privacy.info.lockAfter ?? 5
            onPicked: minutes => app.settings.privacy.setLockAfter(minutes)
        }
    }
    Card {
        glyph: "moon"; title: "Lock after sleep"; detail: "Ask for your password when the computer wakes up"; kind: "control"
        Switch { checked: privacy.info.lockOnResume ?? true; onToggled: on => app.settings.privacy.setLockOnResume(on) }
    }

    Words { height: 40; topPadding: 12; text: "Privacy"; font.weight: Font.DemiBold }
    Card {
        glyph: "history"; title: "Recent files"; detail: "Show the files you opened lately in Start, File Explorer and apps"; kind: "control"
        Switch { checked: privacy.info.recent ?? true; onToggled: on => app.settings.privacy.setRecent(on) }
    }
    Card {
        glyph: "search"; title: "Searching files"; detail: "Index your files so searches find them quickly"; kind: "control"
        Switch { checked: privacy.info.search ?? true; onToggled: on => app.settings.privacy.setSearch(on) }
    }

    Words { height: 40; topPadding: 12; text: "More from KDE"; font.weight: Font.DemiBold }
    Card { glyph: "gear"; title: "Firewall"; kind: "out"; onClicked: app.settings.openKde("kcm_firewall") }
    Card { glyph: "gear"; title: "More screen lock settings"; detail: "Lock screen picture, grace period"; kind: "out"; onClicked: app.settings.openKde("kcm_screenlocker") }
}

import QtQuick
import org.kde.plasma.private.sessions

// What can be done without signing in. As in KDE's lock screen, that isn't
// shutting down, which would lose the person's open work.
Item {
    signal aboutToSleep()
    readonly property var choices: [
        sessions.canSuspend && {label: i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button", "Slee&p").replace("&", ""), glyph: "sleep", run: () => sessions.suspend()},
        sessions.canHibernate && {label: i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button", "&Hibernate").replace("&", ""), glyph: "sleep", run: () => sessions.hibernate()},
        sessions.canSwitchUser && {label: i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button", "Switch &User").replace("&", ""), glyph: "switch", run: () => sessions.switchUser()}
    ].filter(choice => choice)
    SessionManagement {
        id: sessions
        onAboutToSuspend: parent.aboutToSleep()
    }
}

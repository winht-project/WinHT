import QtQuick

// Apps: default apps and the apps that start when you sign in.
Page {
    id: apps
    readonly property var info: app.settings.apps.info

    Card { glyph: "menu"; title: "Installed apps"; detail: "Find, update and remove apps in Discover"; kind: "out"; onClicked: app.settings.openKde("installed") }

    Words { height: 40; topPadding: 12; text: "Default apps"; font.weight: Font.DemiBold }
    Repeater {
        model: apps.info.defaults
        Card {
            required property var modelData
            glyph: "menu"; title: modelData.label; kind: "control"
            Row {
                height: parent.height; spacing: 10
                Icon { y: 24; name: modelData.icon; visible: !!modelData.icon }
                Words { height: parent.height; text: modelData.app; color: app.look.soft }
            }
        }
    }
    Card { glyph: "gear"; title: "Change default apps"; kind: "out"; onClicked: app.settings.openKde("kcm_componentchooser") }

    Words { visible: apps.info.startup.length > 0; height: 40; topPadding: 12; text: "Startup"; font.weight: Font.DemiBold }
    Repeater {
        model: apps.info.startup
        Card {
            required property var modelData
            glyph: "power"; title: modelData.name; detail: "Starts when you sign in"; kind: "control"
            Switch { checked: modelData.on; onToggled: on => app.settings.apps.setStartup(modelData.file, on) }
        }
    }
    Card { glyph: "gear"; title: "More startup apps"; detail: "Add apps and scripts that start when you sign in"; kind: "out"; onClicked: app.settings.openKde("kcm_autostart") }
}

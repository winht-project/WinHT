import QtQuick

// Home: this computer, the settings people use most, the look, and what the computer is.
Page {
    id: home
    readonly property real half: (width - 20 - 10) / 2
    readonly property var info: app.settings.device.info
    Component.onCompleted: app.settings.device.refresh()

    ComputerHeader { network: true }
    Row {
        spacing: 10
        Column {
            width: home.half; spacing: 10
            Panel {
                title: "Recommended settings"; detail: "Recent and commonly used settings"
                PanelRow { glyph: "display"; title: "Display"; onClicked: app.go("display") }
                PanelRow { glyph: "sound"; title: "Sound"; onClicked: app.go("sound") }
                PanelRow { glyph: "clock"; title: "Date & time"; onClicked: app.settings.openKde("kcm_clock") }
            }
            Panel {
                title: "Look and feel"; detail: "Make WinHT work the way you like"
                PanelRow {
                    glyph: "taskbar"; title: "Taskbar buttons"; opens: false
                    Choice {
                        width: 160
                        options: [[true, "Icons only"], [false, "Icons and names"]]
                        value: app.settings.taskbarIcons
                        onPicked: icons => app.settings.setTaskbarIcons(icons)
                    }
                }
                PanelRow {
                    glyph: "menu"; title: "Full right-click menus"; opens: false
                    Switch { checked: !!app.settings.prefs["menus/full_menus"]; onToggled: on => app.settings.setPref("menus/full_menus", on) }
                }
            }
        }
        Column {
            width: home.half; spacing: 10
            Panel {
                title: "Personalize your device"
                Grid {
                    x: 24; columns: 3; spacing: 8
                    bottomPadding: 24
                    Repeater {
                        // The one in use first, as Windows puts it.
                        model: {
                            const all = app.settings.background.wallpapers, now = app.settings.background.current;
                            return all.filter(each => now.startsWith(each.path)).concat(all.filter(each => !now.startsWith(each.path))).slice(0, 6);
                        }
                        Rectangle {
                            id: tile
                            required property var modelData
                            readonly property bool here: app.settings.background.current.startsWith(modelData.path)
                            width: Math.floor((home.half - 48 - 16) / 3); height: Math.round(width * 0.8)
                            radius: 4
                            color: "transparent"
                            border.width: here || tileMouse.containsMouse ? 2 : 0
                            border.color: app.look.link
                            Image {
                                anchors.fill: parent; anchors.margins: tile.here ? 3 : 0
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize: Qt.size(240, 190)
                                source: "file://" + encodeURI(tile.modelData.thumb)
                            }
                            MouseArea { id: tileMouse; anchors.fill: parent; hoverEnabled: true; onClicked: app.settings.background.setWallpaper(tile.modelData.path) }
                        }
                    }
                }
                PanelRow {
                    glyph: "palette"; title: "Color mode"; opens: false
                    Choice {
                        width: 130
                        options: [["light", "Light"], ["dark", "Dark"]]
                        value: app.settings.dark ? "dark" : "light"
                        onPicked: mode => app.settings.setMode(mode)
                    }
                }
                PanelRow { title: "Browse more backgrounds, colors, and themes"; onClicked: app.go("personalization") }
            }
            Panel {
                title: "Your device info"; detail: "View your device and OS specifications"
                Grid {
                    x: 24; columns: 2; columnSpacing: 12; rowSpacing: 16
                    bottomPadding: 24
                    Repeater {
                        model: [["Processor", home.info.processor], ["Installed RAM", home.info.memory], ["Edition", home.info.edition], ["Kernel", home.info.build]]
                        Column {
                            required property var modelData
                            width: (home.half - 60) / 2
                            spacing: 6
                            Words { text: modelData[0] }
                            Words { width: parent.width; text: modelData[1] || "-"; color: app.look.soft; wrapMode: Text.WordWrap; elide: Text.ElideNone }
                        }
                    }
                }
                PanelRow { title: "More device information"; onClicked: app.settings.openKde("kcm_about-distro") }
            }
        }
    }
}

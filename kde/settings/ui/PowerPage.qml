import QtQuick

// System > Power: when the screen turns off and the computer sleeps, through PowerDevil.
Page {
    id: power
    readonly property var info: app.settings.power.info
    readonly property var times: app.settings.power.times.map(seconds => [seconds, seconds === 0 ? "Never"
        : seconds < 3600 ? `${seconds / 60} minute${seconds === 60 ? "" : "s"}` : `${seconds / 3600} hour${seconds === 3600 ? "" : "s"}`])

    Words { height: 40; text: "Screen and sleep"; font.weight: Font.DemiBold }
    Repeater {
        model: app.settings.power.hasBattery ? [["Battery", "On battery power"], ["AC", "When plugged in"]] : [["AC", ""]]
        Column {
            required property var modelData
            width: parent.width; spacing: 4
            Card {
                glyph: "display"; kind: "control"
                title: (modelData[1] ? modelData[1] + ", turn" : "Turn") + " my screen off after"
                Choice {
                    width: 160
                    options: power.times
                    value: power.info[modelData[0]]?.screen ?? 0
                    onPicked: seconds => app.settings.power.setScreen(modelData[0], seconds)
                }
            }
            Card {
                glyph: "moon"; kind: "control"
                title: (modelData[1] ? modelData[1] + ", put" : "Put") + " my device to sleep after"
                Choice {
                    width: 160
                    options: power.times
                    value: power.info[modelData[0]]?.sleep ?? 0
                    onPicked: seconds => app.settings.power.setSleep(modelData[0], seconds)
                }
            }
        }
    }

    Words { height: 40; topPadding: 12; text: "More from KDE"; font.weight: Font.DemiBold }
    Card { glyph: "power"; title: "More power settings"; detail: "Power button, lid, dimming, energy saving"; kind: "out"; onClicked: app.settings.openKde("kcm_powerdevilprofilesconfig") }
}

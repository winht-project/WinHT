import QtQuick

// Personalization > Colors: light or dark, and the accent colour.
Page {
    id: colours

    Card {
        glyph: "palette"; title: "Choose your mode"; detail: "Change the colors that appear in WinHT and your apps"; kind: "control"
        Choice {
            width: 160
            options: [["light", "Light"], ["dark", "Dark"]]
            value: app.settings.dark ? "dark" : "light"
            onPicked: mode => app.settings.setMode(mode)
        }
    }
    Card {
        glyph: "palette"; title: "Accent color"; detail: "Pick one, or let it follow your background"; kind: "control"
        height: 68 + 40 + 5 * 48 + 16
        Choice {
            y: 18; height: 32; width: 160
            options: [[true, "Automatic"], [false, "Manual"]]
            value: app.settings.background.autoAccent
            onPicked: auto => app.settings.background.setAutoAccent(auto)
        }
    }
    // The colours, drawn over the lower part of the card above.
    Item {
        width: parent.width; height: 1
        Words { x: 59; y: -(5 * 48 + 16 + 34); text: "Windows colors"; color: app.look.soft; font.pixelSize: app.look.px(12) }
        Grid {
            x: 59; y: -(5 * 48 + 16)
            columns: 8; spacing: 8
            Repeater {
                model: app.settings.background.accents
                Rectangle {
                    id: swatch
                    required property string modelData
                    readonly property bool here: !app.settings.background.autoAccent && Qt.colorEqual(app.settings.accent, modelData)
                    width: 40; height: 40; radius: 4
                    color: modelData
                    border.width: here || swatchMouse.containsMouse ? 2 : 0
                    border.color: app.look.text
                    Glyph { visible: swatch.here; anchors.centerIn: parent; name: "check"; colour: "#ffffff"; side: 16 }
                    MouseArea { id: swatchMouse; anchors.fill: parent; hoverEnabled: true; onClicked: app.settings.background.setAccent(swatch.modelData) }
                    Accessible.role: Accessible.Button
                    Accessible.name: modelData
                }
            }
        }
    }
    Card { glyph: "palette"; title: "More color settings"; detail: "Color schemes, how windows use the accent"; kind: "out"; onClicked: app.settings.openKde("kcm_colors") }
}

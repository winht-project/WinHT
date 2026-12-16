import QtQuick

// Accessibility > Text size: as Windows, a preview, a slider from 100% to 225%, and Apply.
Page {
    id: sizePage
    property int chosen: app.settings.textSize.percent

    Rectangle {
        width: parent.width; height: 160; radius: 4
        color: app.look.card; border.color: app.look.cardEdge
        Words { x: 24; y: 20; text: "Text size preview"; color: app.look.soft; font.pixelSize: app.look.px(12) }
        Words {
            x: 24; y: 48; width: parent.width - 48; height: 90
            text: "Drag the slider until the text here is easy for you to read, then click Apply."
            font.pixelSize: Math.round(14 * sizePage.chosen / 100)
            wrapMode: Text.WordWrap; elide: Text.ElideNone; verticalAlignment: Text.AlignTop
        }
    }
    Card {
        glyph: "scale"; title: "Text size"; kind: "control"
        Row {
            height: parent.height; spacing: 12
            Words { height: parent.height; text: "100%"; color: app.look.soft; font.pixelSize: app.look.px(12) }
            WinSlider {
                width: 220; from: 100; to: 225; stepSize: 5
                current: sizePage.chosen
                onMoved2: percent => sizePage.chosen = percent
            }
            Words { height: parent.height; text: "225%"; color: app.look.soft; font.pixelSize: app.look.px(12) }
            WinButton {
                y: 18; width: 90; text: "Apply"; accent: true
                opacity: sizePage.chosen !== app.settings.textSize.percent ? 1 : 0.5
                onClicked: app.settings.textSize.apply(sizePage.chosen)
            }
        }
    }
    Card { glyph: "gear"; title: "Fonts"; detail: "Choose the fonts apps use"; kind: "out"; onClicked: app.settings.openKde("kcm_fonts") }
}

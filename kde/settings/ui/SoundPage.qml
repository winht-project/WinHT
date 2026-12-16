import QtQuick

// System > Sound: where sound plays and is heard, and how loud, through PipeWire.
Page {
    id: sound
    readonly property var info: app.settings.sound.info
    Component.onCompleted: app.settings.sound.watch(true)
    Component.onDestruction: app.settings.sound.watch(false)

    Words { height: 40; text: "Output"; font.weight: Font.DemiBold }
    Card {
        glyph: "sound"; title: "Choose where to play sound"; detail: "Apps might have their own settings"; kind: "control"
        Choice {
            width: 280
            options: sound.info.outputs.map(each => [each.name, each.label])
            value: sound.info.output
            onPicked: name => app.settings.sound.setOutput(name)
        }
    }
    Card {
        glyph: sound.info.muted ? "sound-off" : "sound"; title: "Volume"; kind: "control"
        Row {
            height: parent.height; spacing: 12
            Rectangle {
                y: (parent.height - height) / 2; width: 32; height: 32; radius: 4
                color: muteMouse.containsMouse ? app.look.hover : "transparent"
                Glyph { anchors.centerIn: parent; name: sound.info.muted ? "sound-off" : "sound" }
                MouseArea { id: muteMouse; anchors.fill: parent; hoverEnabled: true; onClicked: app.settings.sound.setMuted(!sound.info.muted) }
            }
            WinSlider {
                width: 200
                current: sound.info.volume
                onMoved2: percent => app.settings.sound.setVolume(percent)
            }
            Words { y: 0; height: parent.height; width: 28; text: sound.info.volume; horizontalAlignment: Text.AlignRight }
        }
    }

    Words { height: 40; topPadding: 12; text: "Input"; font.weight: Font.DemiBold }
    Card {
        glyph: "mic"; title: "Choose a device for speaking or recording"; detail: "Apps might have their own settings"; kind: "control"
        Choice {
            width: 280
            options: sound.info.inputs.length ? sound.info.inputs.map(each => [each.name, each.label]) : [["", "No input devices found"]]
            value: sound.info.input
            onPicked: name => { if (name) app.settings.sound.setInput(name); }
        }
    }
    Card {
        visible: sound.info.inputs.length > 0
        glyph: "mic"; title: "Volume"; kind: "control"
        Row {
            height: parent.height; spacing: 12
            Rectangle {
                y: (parent.height - height) / 2; width: 32; height: 32; radius: 4
                color: micMouse.containsMouse ? app.look.hover : "transparent"
                Glyph { anchors.centerIn: parent; name: sound.info.inMuted ? "mic-off" : "mic" }
                MouseArea { id: micMouse; anchors.fill: parent; hoverEnabled: true; onClicked: app.settings.sound.setInputMuted(!sound.info.inMuted) }
            }
            WinSlider {
                width: 200
                current: sound.info.inVolume
                onMoved2: percent => app.settings.sound.setInputVolume(percent)
            }
            Words { height: parent.height; width: 28; text: sound.info.inVolume; horizontalAlignment: Text.AlignRight }
        }
    }

    Words { height: 40; topPadding: 12; text: "More from KDE"; font.weight: Font.DemiBold }
    Card { glyph: "sound"; title: "More sound settings"; detail: "Each app's volume, device profiles, balance"; kind: "out"; onClicked: app.settings.openKde("kcm_pulseaudio") }
}

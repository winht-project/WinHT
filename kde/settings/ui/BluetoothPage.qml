import QtQuick

// Bluetooth & devices: the radio and paired devices through bluetoothctl. Pairing new ones
// uses KDE's wizard, which asks for codes as needed.
Page {
    id: bt
    readonly property var info: app.settings.bluetooth.info
    Component.onCompleted: app.settings.bluetooth.refresh()

    Card {
        glyph: "bluetooth"; kind: "control"
        title: "Bluetooth"
        detail: !bt.info.adapter ? "No Bluetooth adapter was found on this device" : bt.info.on ? "Discoverable as \"" + app.settings.about.name + "\"" : "Off"
        Row {
            height: parent.height; spacing: 16
            WinButton { visible: bt.info.adapter && bt.info.on; y: 18; width: 120; text: "Add device"; onClicked: app.settings.bluetooth.addDevice() }
            Switch { visible: bt.info.adapter; checked: !!bt.info.on; onToggled: on => app.settings.bluetooth.setOn(on) }
        }
    }
    Words { visible: bt.info.devices.length > 0; height: 40; topPadding: 12; text: "Devices"; font.weight: Font.DemiBold }
    Repeater {
        model: bt.info.devices
        Card {
            required property var modelData
            glyph: "bluetooth"; kind: "control"
            title: modelData.name
            detail: modelData.connected ? "Connected" : "Paired"
            Row {
                height: parent.height; spacing: 8
                WinButton {
                    y: 18; width: 110; text: modelData.connected ? "Disconnect" : "Connect"
                    onClicked: app.settings.bluetooth.setConnected(modelData.address, !modelData.connected)
                }
                WinButton { y: 18; width: 110; text: "Remove"; onClicked: app.settings.bluetooth.remove(modelData.address) }
            }
        }
    }

    Words { height: 40; topPadding: 12; text: "Devices settings"; font.weight: Font.DemiBold }
    Card { glyph: "mouse"; title: "Mouse"; detail: "Buttons, pointer speed, scrolling"; onClicked: app.go("mouse") }
    Card { glyph: "keyboard"; title: "Keyboard"; detail: "Key repeat, layouts"; onClicked: app.go("keyboard") }

    Words { height: 40; topPadding: 12; text: "More from KDE"; font.weight: Font.DemiBold }
    Card { glyph: "gear"; title: "More Bluetooth settings"; kind: "out"; onClicked: app.settings.openKde("kcm_bluetooth") }
    Card { glyph: "menu"; title: "Printers"; kind: "out"; onClicked: app.settings.openKde("kcm_printer_manager") }
}

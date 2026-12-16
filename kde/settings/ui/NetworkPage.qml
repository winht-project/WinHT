import QtQuick

// Network & internet: each connection in use with its details, as Windows shows them,
// and the Wi-Fi switch. Joining networks stays with KDE's network applet and page.
Page {
    id: network
    readonly property var info: app.settings.network.info
    Component.onCompleted: app.settings.network.refresh()

    Words { visible: network.info.connections.length === 0; height: 40; text: "Not connected"; color: app.look.soft }
    Repeater {
        model: network.info.connections
        Rectangle {
            id: box
            required property var modelData
            width: parent.width
            height: body.y + body.height + 16
            radius: 4
            color: app.look.card
            border.color: app.look.cardEdge
            Glyph { x: 19; y: 24; side: 20; name: box.modelData.wifi ? "wifi" : "ethernet" }
            Words { x: 59; y: 15; height: 20; text: box.modelData.name }
            Words { x: 59; y: 35; height: 16; text: "Connected"; font.pixelSize: app.look.px(12); color: app.look.soft }
            Rectangle { y: 68; width: parent.width; height: 1; color: app.look.cardEdge }
            Column {
                id: body
                x: 59; y: 69; width: parent.width - x - 44
                Item {
                    width: parent.width; height: 68
                    Words { height: parent.height; text: "Metered connection" }
                    Words { y: 44; text: "Some apps might work differently to reduce data usage on this network"; font.pixelSize: app.look.px(12); color: app.look.soft }
                    Switch {
                        x: parent.width - width; y: 14; height: 40
                        checked: box.modelData.metered
                        onToggled: on => app.settings.network.setMetered(box.modelData.name, on)
                    }
                }
                Rectangle { x: -59; width: box.width; height: 1; color: app.look.cardEdge }
                Item {
                    width: parent.width; height: 52
                    Words { height: parent.height; text: "IP assignment:" }
                    Words { x: 224; height: parent.height; text: box.modelData.automatic ? "Automatic (DHCP)" : "Manual"; color: app.look.soft }
                    WinButton { x: parent.width - width; y: 10; width: 90; text: "Edit"; onClicked: app.settings.openKde("kcm_networkmanagement") }
                }
                Rectangle { x: -59; width: box.width; height: 1; color: app.look.cardEdge }
                Item {
                    width: parent.width; height: facts.height + 24
                    Column {
                        id: facts
                        y: 12; width: parent.width - 110
                        spacing: 4
                        Repeater {
                            model: box.modelData.details
                            Item {
                                required property var modelData
                                width: facts.width; height: Math.max(20, value.implicitHeight)
                                Words { width: 216; text: modelData[0]; verticalAlignment: Text.AlignTop }
                                Words { id: value; x: 224; width: parent.width - 224; text: modelData[1]; color: app.look.soft; verticalAlignment: Text.AlignTop; elide: Text.ElideNone; wrapMode: Text.WrapAnywhere }
                            }
                        }
                    }
                    WinButton {
                        x: parent.width - width; y: 12; width: 90; text: "Copy"
                        onClicked: app.settings.network.copy(box.modelData.details.map(pair => pair[0] + "\t" + pair[1].replace(/\n/g, "\n\t")).join("\n"))
                    }
                }
            }
        }
    }

    Words { height: 40; topPadding: 12; text: "Wireless"; font.weight: Font.DemiBold; visible: network.info.hasWifi ?? false }
    Card {
        visible: network.info.hasWifi ?? false
        glyph: "wifi"; title: "Wi-Fi"; detail: "Connect to, view, and manage known networks from the taskbar"; kind: "control"
        Switch { checked: !!network.info.wifi; onToggled: on => app.settings.network.setWifi(on) }
    }

    Words { height: 40; topPadding: 12; text: "More from KDE"; font.weight: Font.DemiBold }
    Card { glyph: "gear"; title: "Advanced network settings"; detail: "Connections, VPN, proxy, IP and DNS settings"; kind: "out"; onClicked: app.settings.openKde("kcm_networkmanagement") }
}

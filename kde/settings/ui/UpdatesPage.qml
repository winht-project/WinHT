import QtQuick
import QtQuick.Controls.Basic as Controls

// Updates, laid out as Windows Update: the state and its button, the updates that are
// waiting (a list of their own that scrolls, as there can be hundreds), then options.
// Checks with PackageKit, as KDE's Discover does, and installs through Discover.
Page {
    id: updates
    readonly property var info: app.settings.updates.info
    readonly property bool waiting: info.count > 0
    readonly property string filter: find.text.trim().toLowerCase()
    readonly property var shown: filter ? info.packages.filter(each => each.name.toLowerCase().includes(filter)) : info.packages
    Component.onCompleted: if (info.count < 0 && !info.checking) app.settings.updates.check()

    // The state: a big sync mark with a badge, what it means, and the one button.
    Item {
        width: parent.width; height: 112
        Item {
            x: 12; y: 14; width: 80; height: 80
            Glyph {
                id: sync
                anchors.centerIn: parent; side: 72; name: "refresh"; colour: app.look.link
                RotationAnimation on rotation { running: updates.info.checking; loops: Animation.Infinite; from: 0; to: 360; duration: 1400 }
                rotation: 0
            }
            Rectangle {
                visible: !updates.info.checking && (updates.info.paused || updates.info.count >= 0)
                x: 48; y: 48; width: 30; height: 30; radius: 15
                border.width: 2; border.color: app.look.window
                color: updates.info.paused ? (app.look.dark ? "#fce100" : "#9d5d00")
                     : updates.waiting ? app.look.link : (app.look.dark ? "#6ccb5f" : "#0f7b0f")
                Glyph {
                    anchors.centerIn: parent; side: 16
                    name: updates.info.paused ? "pause" : updates.waiting ? "download" : "check"
                    colour: app.look.dark ? "#000000" : "#ffffff"; accent: colour
                }
            }
        }
        Column {
            x: 114; y: 30; width: button.x - x - 16
            Words {
                width: parent.width; height: 28
                font.pixelSize: app.look.px(20); font.weight: Font.DemiBold
                text: updates.info.checking ? "Checking for updates..."
                    : updates.info.paused ? "Updates are paused"
                    : updates.waiting ? (updates.info.count === 1 ? "1 update available" : `${updates.info.count} updates available`)
                    : updates.info.count === 0 ? "You're up to date" : "Check for updates"
            }
            Words {
                width: parent.width; height: 20; color: app.look.soft
                text: updates.info.paused ? `Updates will resume on ${updates.info.pausedUntil}`
                    : updates.info.checked ? "Last checked: " + updates.info.checked : "Not checked yet"
            }
        }
        WinButton {
            id: button
            x: parent.width - width; y: 38; width: 160
            accent: updates.waiting && !updates.info.paused
            enabled: !updates.info.checking
            opacity: enabled ? 1 : 0.5
            text: updates.info.checking ? "Checking..." : updates.info.paused ? "Resume updates" : updates.waiting ? "Install all" : "Check for updates"
            onClicked: updates.info.paused ? app.settings.updates.resume()
                     : updates.waiting ? app.settings.openKde("updates") : app.settings.updates.check()
        }
    }

    // What's waiting: a name, its new version and where it comes from, security first.
    Expander {
        visible: updates.waiting
        glyph: "download"
        title: "Available updates"
        detail: `${updates.info.count} package${updates.info.count === 1 ? "" : "s"}` + (updates.info.security ? `, ${updates.info.security} for security` : "")
        open: true
        control: WinButton {
            y: (parent.height - height) / 2; width: 120
            text: "Check again"
            enabled: !updates.info.checking; opacity: enabled ? 1 : 0.5
            onClicked: app.settings.updates.check()
        }

        Rectangle {
            x: 20; width: parent.width - 40; height: 32; radius: 4
            color: find.activeFocus ? app.look.fieldInUse : app.look.field
            border.color: app.look.fieldEdge
            Rectangle { visible: find.activeFocus; x: 1; y: parent.height - 2; width: parent.width - 2; height: 2; color: app.look.link }
            TextInput {
                id: find
                x: 11; width: parent.width - 44; height: parent.height
                verticalAlignment: TextInput.AlignVCenter; clip: true
                color: app.look.text; selectionColor: app.look.link
                font.family: app.look.family; font.pixelSize: app.look.px(14)
                Words { visible: !find.text; height: parent.height; text: "Find a package"; color: app.look.soft }
            }
            Glyph { x: parent.width - 28; y: 8; name: "search"; side: 16; colour: app.look.soft }
        }
        Item { width: 1; height: 8 }
        // Column names.
        Item {
            x: 20; width: parent.width - 40; height: 28
            Words { x: 32; width: list.nameWidth - 32; height: parent.height; text: "Name"; font.pixelSize: app.look.px(12); color: app.look.soft }
            Words { x: list.nameWidth; width: list.versionWidth; height: parent.height; text: "New version"; font.pixelSize: app.look.px(12); color: app.look.soft }
            Words { x: list.nameWidth + list.versionWidth; width: parent.width - x; height: parent.height; text: "From"; font.pixelSize: app.look.px(12); color: app.look.soft }
        }
        ListView {
            id: list
            readonly property int rowHeight: Math.max(36, app.look.px(14) + 20)
            readonly property real nameWidth: Math.round(width * 0.46)
            readonly property real versionWidth: Math.round(width * 0.34)
            x: 20; width: parent.width - 40
            height: Math.max(rowHeight, Math.min(count, 12) * rowHeight)
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: updates.shown
            Controls.ScrollBar.vertical: Controls.ScrollBar {
                policy: list.contentHeight > list.height ? Controls.ScrollBar.AlwaysOn : Controls.ScrollBar.AlwaysOff
                width: 14; padding: 4
                contentItem: Rectangle {
                    implicitWidth: 2
                    x: parent.width - width - 4
                    width: parent.hovered || parent.pressed ? 6 : 2
                    radius: 3
                    color: app.look.dark ? "#9f9f9f" : "#868686"
                }
            }
            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property bool security: modelData.kind === "Security"
                width: list.width - 14; height: list.rowHeight; radius: 4
                color: hover.containsMouse ? app.look.hover : "transparent"
                Accessible.role: Accessible.ListItem
                Accessible.name: `${modelData.name} ${modelData.version}` + (security ? ", security update" : "")
                Rectangle { visible: row.index > 0; width: parent.width; height: 1; color: app.look.cardEdge }
                Glyph { x: 6; y: (parent.height - height) / 2; side: 16; name: row.security ? "shield" : "package"; colour: row.security ? app.look.link : app.look.soft; accent: app.look.link }
                Words { x: 32; width: list.nameWidth - 40; height: parent.height; text: row.modelData.name }
                Words { x: list.nameWidth; width: list.versionWidth - 8; height: parent.height; text: row.modelData.version; color: app.look.soft; font.pixelSize: app.look.px(12) }
                Words { x: list.nameWidth + list.versionWidth; width: parent.width - x - 8; height: parent.height; text: row.modelData.repo; color: app.look.soft; font.pixelSize: app.look.px(12) }
                MouseArea { id: hover; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
            }
            Words {
                visible: list.count === 0
                x: 32; height: list.rowHeight; text: "No package matches that name"; color: app.look.soft
            }
        }
    }

    Words { height: 40; topPadding: 12; text: "More options"; font.weight: Font.DemiBold }
    Card {
        glyph: "pause"; title: "Pause updates"
        detail: updates.info.paused ? `Paused until ${updates.info.pausedUntil}. No update notifications or automatic updates until then` : "No update notifications or automatic updates for a while"
        kind: "control"
        WinButton {
            visible: updates.info.paused
            y: (parent.height - height) / 2; width: 150
            text: "Resume updates"
            onClicked: app.settings.updates.resume()
        }
        Choice {
            visible: !updates.info.paused
            width: 180; value: 0
            options: [[0, "Pick a duration"], [1, "Pause for 1 week"], [2, "Pause for 2 weeks"], [3, "Pause for 3 weeks"], [4, "Pause for 4 weeks"], [5, "Pause for 5 weeks"]]
            onPicked: weeks => app.settings.updates.pause(weeks)
        }
    }
    Card {
        glyph: "download"; title: "Install updates automatically"
        detail: "Discover installs them in the background, and they finish when you restart"
        kind: "control"
        Switch { checked: updates.info.automatic; onToggled: on => app.settings.updates.setAutomatic(on) }
    }
    Card { glyph: "history"; title: "Update history"; detail: "What was installed, removed or updated, and when"; onClicked: app.go("updatehistory") }
    Card { glyph: "gear"; title: "Advanced options"; detail: "How often to check, offline updates, and more in KDE's settings"; kind: "out"; onClicked: app.settings.openKde("kcm_updates") }
}

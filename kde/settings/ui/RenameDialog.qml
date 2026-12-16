import QtQuick
import QtQuick.Controls.Basic

// "Rename your PC", as Windows asks it. KDE asks for your password if it needs it.
Popup {
    id: dialog
    readonly property string problem: app.settings.about.check(field.text.trim())
    function ask() { field.text = ""; open(); field.forceActiveFocus(); }
    function done() {
        const name = field.text.trim();
        if (!name || problem) return;
        app.settings.about.rename(name);
        close();
    }

    anchors.centerIn: parent
    modal: true
    width: 540; padding: 0
    background: Rectangle { color: app.look.menu; border.color: app.look.menuEdge; radius: 8 }
    Overlay.modal: Rectangle { color: "#4d000000" }
    contentItem: Column {
        Item {
            width: dialog.width; height: 214
            Words { x: 24; y: 24; text: "Rename your PC"; font.pixelSize: app.look.px(20); font.weight: Font.DemiBold }
            Words {
                x: 24; y: 66; width: parent.width - 48
                text: "You can use a combination of letters, hyphens, and numbers."
                wrapMode: Text.WordWrap
            }
            Words { x: 24; y: 96; text: "Current PC name: " + app.settings.about.name; color: app.look.soft }
            Rectangle {
                x: 24; y: 132; width: parent.width - 48; height: 32; radius: 4
                clip: true
                color: field.activeFocus ? app.look.link : app.look.field
                Rectangle {
                    width: parent.width; height: parent.height - (field.activeFocus ? 2 : 0); radius: 4
                    color: field.activeFocus ? app.look.fieldInUse : "transparent"
                    border.color: app.look.fieldEdge
                }
                TextInput {
                    id: field
                    x: 11; width: parent.width - 22; height: parent.height
                    verticalAlignment: Text.AlignVCenter
                    font.family: app.look.family; font.pixelSize: app.look.px(14)
                    color: app.look.text
                    selectionColor: app.look.accent
                    selectByMouse: true; clip: true
                    maximumLength: 63
                    Keys.onReturnPressed: dialog.done()
                    Keys.onEscapePressed: dialog.close()
                }
            }
            Words {
                x: 24; y: 174; width: parent.width - 48
                text: dialog.problem
                color: app.look.dark ? "#ff99a4" : "#c42b1c"
                font.pixelSize: app.look.px(12)
            }
        }
        Rectangle {
            width: dialog.width; height: 80
            color: app.look.dark ? "#202020" : "#f3f3f3"
            bottomLeftRadius: 8; bottomRightRadius: 8
            Row {
                x: 24; y: 24; spacing: 8
                WinButton {
                    width: 242; text: "Next"; accent: true
                    enabled: !!field.text.trim() && !dialog.problem
                    opacity: enabled ? 1 : 0.5
                    onClicked: dialog.done()
                }
                WinButton { width: 242; text: "Cancel"; onClicked: dialog.close() }
            }
        }
    }
}

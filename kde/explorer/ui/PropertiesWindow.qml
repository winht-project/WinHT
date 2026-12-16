import QtQuick

OldWindow {
    id: window
    required property var facts
    property bool readOnly: facts.info.readOnly
    property string name: facts.info.name
    icon: facts.info.icon
    title: facts.info.name + " Properties"
    tabs: facts.info.one ? [["General", general], ["Security", security]] : [["General", general]]
    function apply() {
        if (!facts.apply(name, readOnly)) return false;
        changed = false;
        return true;
    }
    onApplied: apply()
    onAccepted: if (!changed || apply()) close()
    Component.onDestruction: facts.stop()

    Component {
        id: general
        Item {
            id: page
            readonly property var info: window.facts.info
            Picture { x: 13; y: 11; side: 32; name: page.info.icon }
            Rectangle {
                x: 86; y: 18; width: 246; height: 22
                radius: 3
                color: edit.activeFocus ? "#0067c0" : "#868686"
                Rectangle { width: parent.width; height: parent.height - (edit.activeFocus ? 2 : 1); radius: 3; color: "#ffffff"; border.color: "#e5e5e5" }
                TextInput {
                    id: edit
                    anchors { fill: parent; leftMargin: 5; rightMargin: 5; bottomMargin: 2 }
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true; selectByMouse: true
                    readOnly: !page.info.renames
                    text: page.info.name
                    selectionColor: "#0078d7"
                    font { family: app.look.family; pixelSize: app.look.px(11) }
                    onTextEdited: { window.name = text; window.changed = true; }
                }
            }
            Repeater {
                model: [52, 200, 239]
                Rectangle { required property int modelData; x: 14; y: modelData; width: 318; height: 1; color: "#a0a0a0" }
            }
            Repeater {
                model: page.info.drive
                    ? [[64, "Type:", page.info.kind], [90, "File system:", page.info.system], [116, "Used space:", window.facts.total.taken],
                       [142, "Free space:", window.facts.total.free], [168, "Capacity:", window.facts.total.capacity], [214, "Created:", page.info.created], [253, "Attributes:", ""]]
                    : [[64, "Type:", page.info.kind], [90, "Location:", page.info.place], [116, "Size:", window.facts.total.size], [142, "Size on disk:", window.facts.total.disk],
                       page.info.folder || !page.info.one ? [168, "Contains:", window.facts.total.contains] : [168, "Modified:", page.info.modified],
                       [214, "Created:", page.info.created], [253, "Attributes:", ""]]
                Item {
                    required property var modelData
                    y: modelData[0]
                    OldText { x: 14; text: parent.modelData[1] }
                    OldText { x: 87; width: 246; text: parent.modelData[2] }
                }
            }
            OldCheck {
                x: 94; y: 252
                label: page.info.folder || !page.info.one ? "Read-only (Only applies to files in folder)" : "Read-only"
                enabled: page.info.one && !page.info.folder && page.info.mine
                some: page.info.folder || !page.info.one
                on: window.readOnly
                onClicked: { window.readOnly = !window.readOnly; window.changed = true; }
            }
            // On Linux, hidden files are the ones whose name starts with a dot.
            OldCheck { x: 94; y: 275; label: "Hidden"; enabled: false; on: page.info.hidden }
        }
    }
    Component {
        id: security
        Item {
            id: page
            property var people: window.facts.people()
            property int at: 0
            Connections { target: window.facts; function onTotalChanged() { page.people = window.facts.people(); } }
            OldText { x: 13; y: 12; text: "Object name:" }
            OldText { x: 92; y: 12; width: 242; text: window.facts.info.path }
            OldText { x: 13; y: 42; text: "Group or user names:" }
            Rectangle {
                x: 14; y: 58; width: 319; height: 88; color: "#ffffff"; border.color: "#828790"
                Column {
                    x: 1; y: 1
                    Repeater {
                        model: page.people
                        Rectangle {
                            id: person
                            required property var modelData
                            required property int index
                            width: 317; height: 17
                            color: index === page.at ? "#0078d7" : "transparent"
                            Picture { x: 5; name: person.modelData.icon }
                            OldText { x: 23; height: 17; verticalAlignment: Text.AlignVCenter; text: person.modelData.label; color: person.index === page.at ? "#ffffff" : "#000000" }
                            MouseArea { anchors.fill: parent; onClicked: page.at = person.index }
                        }
                    }
                }
            }
            OldText { x: 13; y: 154; text: "To change permissions, click Edit." }
            OldButton { x: 244; y: 153; width: 88; label: "Edit..."; onClicked: { window.facts.editInKde(); window.close(); } }
            OldText { x: 13; y: 189; text: "Permissions for " + (page.people[page.at]?.name ?? "") }
            OldText { x: 222; y: 189; text: "Allow" }
            OldText { x: 284; y: 189; text: "Deny" }
            Rectangle {
                x: 14; y: 205; width: 319; height: 118; color: "#ffffff"; border.color: "#828790"
                Repeater {
                    model: page.people[page.at]?.rights ?? []
                    Item {
                        required property var modelData
                        required property int index
                        y: 6 + index * 18
                        OldText { x: 12; text: parent.modelData[0] }
                        Glyph { x: parent.modelData[1] ? 211 : 273; y: -1; name: "check"; colour: "#909090" }
                    }
                }
            }
        }
    }
}

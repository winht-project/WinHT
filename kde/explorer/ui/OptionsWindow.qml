import QtQuick

OldWindow {
    id: window
    property var values: Object.assign({}, app.explorer.options)
    title: "Folder Options"
    width: 372; height: 475
    tabs: [["General", general], ["View", view]]
    function set(name, value) { values = Object.assign({}, values, {[name]: value}); changed = true; }
    function apply() {
        const now = app.explorer.options;
        for (const name in values) if (values[name] !== now[name]) app.explorer.setOption(name, values[name]);
        changed = false;
    }
    onApplied: apply()
    onAccepted: { apply(); close(); }
    function restore(names) { for (const name of names) set(name, app.explorer.usualOptions[name]); }

    Component {
        id: general
        Item {
            OldText { x: 15; y: 16; text: "Open File Explorer to:" }
            OldCombo { z: 1; x: 124; y: 12; width: 219; names: ["Home", "This PC"]; at: window.values.start === "pc" ? 1 : 0; onPicked: index => window.set("start", index ? "pc" : "home") }
            OldGroup {
                x: 15; y: 46; width: 329; height: 70; title: "Click items as follows"
                OldCheck { x: 51; y: 20; round: true; label: "Single-click to open an item (point to select)"; on: window.values.single_click; onClicked: window.set("single_click", true) }
                OldCheck { x: 51; y: 42; round: true; label: "Double-click to open an item (single-click to select)"; on: !window.values.single_click; onClicked: window.set("single_click", false) }
            }
            OldGroup {
                x: 15; y: 128; width: 329; height: 48; title: "Privacy"
                OldCheck { x: 51; y: 20; label: "Show recently used files"; on: window.values.recent; onClicked: window.set("recent", !window.values.recent) }
            }
            OldButton { x: 238; y: 190; width: 106; label: "Restore Defaults"; onClicked: window.restore(["start", "single_click", "recent"]) }
        }
    }
    Component {
        id: view
        Item {
            OldText { x: 15; y: 14; text: "Advanced settings:" }
            Rectangle {
                x: 15; y: 30; width: 329; height: 190; color: "#ffffff"; border.color: "#828790"
                Picture { x: 5; y: 5; name: "folder" }
                OldText { x: 24; y: 6; text: "Files and Folders" }
                Column {
                    x: 24; y: 24; spacing: 1
                    OldCheck { label: "Always show icons, never thumbnails"; on: !window.values.thumbnails; onClicked: window.set("thumbnails", !window.values.thumbnails) }
                    OldCheck { label: "Display the full path in the title bar"; on: window.values.full_path; onClicked: window.set("full_path", !window.values.full_path) }
                    Item { width: 200; height: 16; Picture { name: "folder" } OldText { x: 19; y: 1; text: "Hidden files and folders" } }
                    OldCheck { x: 19; round: true; label: "Don't show hidden files, folders, or drives"; on: !window.values.hidden; onClicked: window.set("hidden", false) }
                    OldCheck { x: 19; round: true; label: "Show hidden files, folders, and drives"; on: window.values.hidden; onClicked: window.set("hidden", true) }
                    OldCheck { label: "Hide extensions for known file types"; on: !window.values.extensions; onClicked: window.set("extensions", !window.values.extensions) }
                }
            }
            OldButton { x: 238; y: 234; width: 106; label: "Restore Defaults"; onClicked: window.restore(["thumbnails", "full_path", "hidden", "extensions"]) }
        }
    }
}

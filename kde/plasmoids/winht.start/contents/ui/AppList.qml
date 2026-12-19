import QtQuick
import QtQuick.Controls as Controls

/** Apps or files under each other, under their first letter or kind. */
ListView {
    id: list

    required property var menu
    property bool details: false
    property bool openFirst: false

    clip: interactive
    boundsBehavior: Flickable.StopAtBounds
    // Keeps every row loaded, so the arrow keys can reach them.
    cacheBuffer: 20000
    WheelScroll { view: list }
    Controls.ScrollBar.vertical: ScrollLine {
        policy: list.interactive && size < 1 ? Controls.ScrollBar.AsNeeded : Controls.ScrollBar.AlwaysOff
    }

    section.property: "group"
    section.delegate: Label {
        required property string section
        x: 12
        height: section ? 36 : 0
        verticalAlignment: Text.AlignVCenter
        font.weight: Font.DemiBold
        text: section
    }
    delegate: Entry {
        menu: list.menu
        source: list.model
        width: ListView.view.width - 12
        height: detail ? 56 : 40
        iconSize: detail ? 32 : 24
        detail: list.details ? model.description ?? "" : ""
        first: list.openFirst && index === 0
    }
}

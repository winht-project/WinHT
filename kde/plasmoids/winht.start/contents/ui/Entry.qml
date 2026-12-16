import QtQuick
import org.kde.kirigami as Kirigami

/**
 * One app or file from one of Kicker's models: a tile with its name below, a
 * row with its name beside it, or a bare icon.
 */
MouseArea {
    id: entry

    enum Kind { Tile, Row, Icon }

    required property int index
    required property var model
    required property var menu
    // The Kicker model that the index belongs to.
    required property var source

    // Marks what the arrow keys can reach.
    readonly property bool reachable: true
    property int kind: Entry.Row
    property int iconSize: kind === Entry.Row ? 24 : 32
    property string detail: ""
    // The search result that Enter opens before any arrow key is pressed.
    property bool first: false
    readonly property bool current: menu.current === entry

    function open() {
        menu.launch(source, index);
    }

    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    Accessible.role: Accessible.Button
    Accessible.name: model.display ?? ""
    Accessible.onPressAction: open()

    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            menu.showActions(entry, mouse.x, mouse.y);
        else
            open();
    }

    Highlight {
        anchors.fill: parent
        anchors.margins: entry.kind === Entry.Icon ? -10 : 0
        hovered: entry.containsMouse
        pressed: entry.pressed
        current: entry.current || (entry.first && !entry.menu.current)
        focused: entry.current
    }

    Kirigami.Icon {
        id: icon
        x: entry.kind === Entry.Row ? 12 : (entry.width - width) / 2
        y: entry.kind === Entry.Tile ? 14 : (entry.height - height) / 2
        width: entry.iconSize
        height: entry.iconSize
        animated: false
        source: entry.model.decoration
    }

    Label {
        visible: entry.kind === Entry.Tile
        x: 4
        y: 50
        width: entry.width - 8
        horizontalAlignment: Text.AlignHCenter
        text: entry.model.display ?? ""
    }

    Column {
        visible: entry.kind === Entry.Row
        anchors {
            left: icon.right
            leftMargin: 12
            right: parent.right
            rightMargin: 14
            verticalCenter: parent.verticalCenter
        }

        Label {
            width: parent.width
            text: entry.model.display ?? ""
        }

        Label {
            visible: text !== ""
            width: parent.width
            color: colours.textSecondary
            text: entry.detail
        }
    }
}

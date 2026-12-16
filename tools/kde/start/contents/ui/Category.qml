import QtQuick
import org.kde.kirigami as Kirigami

/**
 * A card for one category: its first apps, and small icons for the rest. Four
 * apps fit; with more, the fourth place opens the whole category.
 */
Item {
    id: card

    required property var menu
    required property string title
    required property var apps
    readonly property bool more: apps.count > 4

    width: 156
    height: 204

    Rectangle {
        width: 156
        height: 156
        radius: 8
        color: colours.card
        border.color: colours.cardStroke
    }

    Repeater {
        model: card.apps

        Loader {
            id: place

            required property int index
            required property var model

            active: index < (card.more ? 3 : 4)
            x: 28 + 68 * (index % 2)
            y: 28 + 68 * Math.floor(index / 2)
            sourceComponent: Entry {
                menu: card.menu
                source: card.apps
                index: place.index
                model: place.model
                kind: Entry.Icon
                width: 32
                height: 32
            }
        }
    }

    MouseArea {
        id: rest

        readonly property bool reachable: visible
        readonly property bool current: card.menu.current === rest

        function open() {
            card.menu.showList(card.title, card.apps, false);
        }

        visible: card.more
        x: 96
        y: 96
        width: 32
        height: 32
        hoverEnabled: true
        Accessible.role: Accessible.Button
        Accessible.name: i18n("All of %1", card.title)
        Accessible.onPressAction: open()
        onClicked: open()

        Highlight {
            anchors.fill: parent
            anchors.margins: -10
            hovered: rest.containsMouse
            pressed: rest.pressed
            current: rest.current
            focused: rest.current
        }

        Repeater {
            model: card.more ? card.apps : null

            Loader {
                id: small

                required property int index
                required property var model

                active: index >= 3 && index < 7
                x: -1 + 18 * ((index - 3) % 2)
                y: -1 + 18 * Math.floor((index - 3) / 2)
                sourceComponent: Kirigami.Icon {
                    width: 16
                    height: 16
                    animated: false
                    source: small.model.decoration
                }
            }
        }
    }

    Label {
        y: 168
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: card.title
    }
}

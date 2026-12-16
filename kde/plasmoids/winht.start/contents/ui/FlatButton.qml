import QtQuick
import org.kde.kirigami as Kirigami

/** A button with an icon, words, or both. */
MouseArea {
    id: button

    property string icon: ""
    property string text: ""
    property string name: text
    // A small symbol after the words.
    property string arrow: ""
    property int size: 12
    property int iconSize: 16
    property alias spacing: row.spacing
    property alias content: extra.data

    implicitHeight: 32
    implicitWidth: row.implicitWidth + (text ? 24 : 16)
    hoverEnabled: true
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: name
    Accessible.onPressAction: clicked(null)
    Keys.onReturnPressed: clicked(null)
    Keys.onEnterPressed: clicked(null)
    Keys.onSpacePressed: clicked(null)

    Highlight {
        anchors.fill: parent
        hovered: button.containsMouse
        pressed: button.pressed
        focused: button.activeFocus
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8

        Item {
            id: extra
            anchors.verticalCenter: parent.verticalCenter
            visible: children.length > 0
            width: childrenRect.width
            height: childrenRect.height
        }

        Kirigami.Icon {
            visible: button.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: button.iconSize
            height: button.iconSize
            source: button.icon
            color: colours.text
            isMask: true
        }

        Label {
            visible: button.text !== ""
            anchors.verticalCenter: parent.verticalCenter
            size: button.size
            text: button.text
        }

        Kirigami.Icon {
            visible: button.arrow !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: 12
            height: 12
            source: button.arrow
            color: colours.text
            isMask: true
        }
    }
}

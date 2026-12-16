import QtQuick
import QtQuick.Controls.Basic as Basic

/** Windows 11's scroll bar: a thin line that thickens under the pointer. */
Basic.ScrollBar {
    id: bar

    policy: size < 1 ? Basic.ScrollBar.AsNeeded : Basic.ScrollBar.AlwaysOff
    width: 14
    padding: 4
    topPadding: 17
    bottomPadding: 17
    minimumSize: 0.1

    contentItem: Item {
        Rectangle {
            anchors.right: parent.right
            width: bar.hovered || bar.pressed ? 6 : 2
            height: parent.height
            radius: width / 2
            color: colours.scroll
        }
    }
    background: null
}

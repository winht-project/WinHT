import QtQuick
import org.kde.plasma.extras as PlasmaExtras

/** A right-click menu. Items are { text, icon, enabled, separator, title, checkable, checked, items, run }. */
Item {
    id: root

    property var items: []

    visible: false

    function open(parent, x, y, list) {
        items = [];
        items = list;
        menu.visualParent = parent;
        menu.open(x, y);
    }

    function openAbove(parent, list) {
        items = [];
        items = list;
        menu.visualParent = parent;
        menu.placement = PlasmaExtras.Menu.TopPosedRightAlignedPopup;
        menu.openRelative();
    }

    PlasmaExtras.Menu {
        id: menu
    }

    Instantiator {
        model: root.items
        delegate: item
        onObjectAdded: (index, object) => menu.addMenuItem(object)
        onObjectRemoved: (index, object) => menu.removeMenuItem(object)
    }

    Component {
        id: submenu

        PlasmaExtras.Menu {}
    }

    Component {
        id: item

        PlasmaExtras.MenuItem {
            id: menuItem

            required property var modelData
            readonly property var children: modelData.items ?? []
            readonly property var sub: children.length ? submenu.createObject(menuItem, { visualParent: action }) : null

            text: modelData.text ?? ""
            icon: modelData.icon ?? null
            enabled: !modelData.title && (modelData.enabled ?? true)
            separator: modelData.separator ?? false
            section: modelData.title ?? false
            checkable: modelData.checkable ?? false
            checked: modelData.checked ?? false
            onClicked: modelData.run?.()

            readonly property Instantiator instantiator: Instantiator {
                model: menuItem.children
                delegate: item
                onObjectAdded: (index, object) => menuItem.sub.addMenuItem(object)
                onObjectRemoved: (index, object) => menuItem.sub.removeMenuItem(object)
            }
        }
    }
}

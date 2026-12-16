import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

/**
 * Makes KDE's system tray look like Windows 11's: 32px for each icon, the arrow
 * for hidden ones first, and the network, sound and battery last. It also has
 * Windows' highlights: one behind the icon under the pointer, and one behind the
 * icon whose popup is open. KDE has no highlight on hover, and draws the other
 * one wider than the icon's space, over its neighbours.
 *
 * A theme can't change that, as the tray is compiled into Plasma. So this looks
 * for the tray in the same panel as the Start button and adjusts it from outside. If a later Plasma moves things around, it finds
 * nothing to change and the tray looks as KDE made it.
 */
Item {
    id: root

    property Item tray: null
    property Item original: null
    property int tries: 0
    property bool on: true

    visible: false

    function find(item) {
        if ("systemTrayState" in item && "visibleLayout" in item) return item;
        for (const child of item.children) {
            const found = find(child);
            if (found) return found;
        }
        return null;
    }

    Timer {
        // The tray can load after the Start button, or be added much later.
        interval: root.tries < 30 ? 1000 : 30000
        running: !root.tray
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.tries++;
            const panel = root.Window.window?.contentItem;
            const found = panel ? root.find(panel) : null;
            if (!found) return;
            root.original = Array.from(found.children).find(child => "highlightedItem" in child && "imagePath" in child) ?? null;
            root.tray = found;
            root.tries = 0;
        }
    }

    Binding {
        target: root.original
        when: root.original !== null
        property: "visible"
        value: false
    }

    // The arrow and spacing only change in a taskbar like WinHT's, along the top
    // or bottom with one row. A spacing that someone chose stays.
    readonly property bool flat: on && tray !== null && !tray.vertical && tray.oneRowOrColumn
    readonly property Item grid: tray?.visibleLayout ?? null
    readonly property bool first: flat && arrow !== null && !tray.reverseLayout
    readonly property int step: flat && grid.smallSizeCellLength === 30 && !grid.autoSize ? 32 : 0

    Binding {
        target: root.grid
        when: root.step > 0
        property: "cellWidth"
        value: root.step
    }
    Binding {
        target: root.arrow
        when: root.step > 0
        property: "implicitWidth"
        value: root.step
    }
    Binding {
        target: root.first ? root.arrow.Layout : null
        when: root.first
        property: "column"
        value: 0
    }
    Binding {
        target: root.first ? root.grid.Layout : null
        when: root.first
        property: "column"
        value: 1
    }

    // Windows' arrow is smaller and bolder than KDE's, and turns over when open.
    Instantiator {
        model: root.flat && root.arrow ? Array.from(root.arrow.children).filter(child => "source" in child && child !== chevron) : []
        delegate: Binding {
            required property var modelData
            target: modelData
            property: "visible"
            value: false
        }
    }
    Image {
        id: chevron
        parent: root.arrow ?? root
        anchors.centerIn: parent
        visible: root.flat
        opacity: press.active ? 0.78 : 1
        width: 16
        height: 16
        sourceSize: Qt.size(Math.round(16 * Screen.devicePixelRatio), Math.round(16 * Screen.devicePixelRatio))
        source: "data:image/svg+xml;utf8," + encodeURIComponent(
            `<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16"><path d="M3 10.200 8 5.500l5 4.700" fill="none" stroke="${root.arrow?.Kirigami.Theme.textColor ?? "#000000"}" stroke-width="1.500" stroke-linecap="round" stroke-linejoin="round"/></svg>`)
        rotation: root.state?.expanded && root.openItem === root.arrow ? 180 : 0
        Behavior on rotation { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
    }

    // Where each icon goes. The tray's own list keeps its order, as its popup
    // and settings depend on it, and the icons are only moved sideways.
    readonly property var last: ["org.kde.plasma.networkmanagement", "org.kde.plasma.volume", "org.kde.plasma.battery"]
    property var moves: []

    function arrange() {
        const count = flat && !tray.reverseLayout ? grid.count : 0;
        const rank = index => last.indexOf(grid.itemAtIndex(index)?.item?.itemId ?? "");
        const order = Array.from({length: count}, (_, index) => index).sort((a, b) => rank(a) - rank(b) || a - b);
        const found = [];
        order.forEach((index, place) => found[index] = place - index);
        moves = found;
    }

    onFlatChanged: arrange()
    onGridChanged: arrange()
    Connections {
        target: root.grid
        function onCountChanged() { Qt.callLater(root.arrange); }
    }

    // Gives the tray its own look back if the Start button is removed.
    Component.onDestruction: {
        on = false;
        if (original) original.visible = true;
        for (let index = 0; index < (grid?.count ?? 0); index++) {
            const place = grid.itemAtIndex(index);
            if (place) place.transform = [];
        }
    }

    component Box: TrayBox {
        id: highlight
        property Item target: null
        property bool open: false
        readonly property bool hovered: {
            if (!target || !pointer?.hovered) return false;
            const at = across ? pointer.point.position.x - x : pointer.point.position.y - y;
            return at >= 0 && at < (across ? width : height);
        }
        readonly property bool across: root.tray ? !root.tray.vertical : true

        parent: root.tray
        z: -1
        visible: opacity > 0
        opacity: target && (hovered || open) ? 1 : 0
        dark: root.tray ? root.tray.Kirigami.Theme.backgroundColor.hslLightness < 0.5 : false
        pressed: target === root.arrow ? press.active : target?.iconContainer?.pressed ?? false

        // Windows dims an icon while the mouse is down.
        Binding {
            target: highlight.target?.iconContainer ?? null
            when: highlight.pressed
            property: "opacity"
            value: 0.78
        }

        // Read again whenever anything in the tray moves.
        readonly property point corner: {
            if (!target || !root.tray) return Qt.point(0, 0);
            root.tray.width; root.tray.height; root.grid?.x; root.moves; target.width; target.height; target.x; target.parent?.x; target.parent?.y;
            return root.tray.mapFromItem(target, 0, 0);
        }
        // As wide as the icon's space and 40px tall, in the middle of the taskbar.
        width: across ? target?.width ?? 0 : 40
        height: across ? 40 : target?.height ?? 0
        x: across ? corner.x : ((root.tray?.width ?? 0) - 40) / 2
        y: across ? ((root.tray?.height ?? 0) - 40) / 2 : corner.y

        Behavior on opacity {
            NumberAnimation { duration: 80 }
        }
    }

    // Icons take the pointer for themselves, so this watches the whole tray.
    HoverHandler {
        id: pointer
        parent: root.tray
    }

    PointHandler {
        id: press
        parent: root.arrow
        acceptedButtons: Qt.LeftButton
    }

    // What the tray's popup belongs to: an icon, or the arrow for hidden ones.
    readonly property var state: tray?.systemTrayState ?? null
    readonly property Item openItem: {
        if (!state?.expanded) return null;
        const place = state.activeApplet?.parent;
        return place?.inVisibleLayout ? place.container : arrow;
    }
    readonly property Item arrow: {
        const layout = tray?.visibleLayout?.parent;
        return layout ? Array.from(layout.children).find(child => "wasExpanded" in child) ?? null : null;
    }

    Instantiator {
        id: boxes
        model: root.tray?.visibleLayout ?? null ? root.tray.visibleLayout.count : 0

        delegate: Box {
            id: box
            required property int index

            // The grid makes its icons a moment after it counts them.
            function look() {
                // A box can be gone by the time a delayed call comes.
                if (!root) return;
                const place = root.grid?.itemAtIndex(index) ?? null;
                target = place?.item ?? null;
                if (place && shift) place.transform = [shift];
                Qt.callLater(root.arrange);
            }
            property Translate shift: Translate { x: (root.moves[box.index] ?? 0) * (root.grid?.cellWidth ?? 0) }
            property Connections moved: Connections {
                target: box.target?.parent ?? null
                function onIndexChanged() { Qt.callLater(box.look); }
            }

            open: target !== null && root.openItem === target
            Component.onCompleted: look()

            property Connections changes: Connections {
                target: root.tray?.visibleLayout?.contentItem ?? null
                function onChildrenChanged() { Qt.callLater(box.look); }
            }
            property Timer late: Timer {
                running: !box.target
                interval: 500
                repeat: true
                onTriggered: box.look()
            }
        }
    }

    Box {
        target: root.arrow
        open: target !== null && root.openItem === target
    }
}

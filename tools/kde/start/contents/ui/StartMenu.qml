/*
 * The Start menu: pinned apps, recent ones and every app on one page, a longer
 * list, or search results. Sizes are from a Windows 11 screenshot. Typing always
 * goes to the search box, and the arrow keys move through what is below it.
 */
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtQuick.Window
import org.kde.coreaddons as KCoreAddons
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

FocusScope {
    id: root

    required property var applet

    // The popup's own margin, which this menu paints over up to the 1px border.
    readonly property int edge: 8
    readonly property bool searching: search.text.trim() !== ""
    readonly property var pins: applet.apps.favoritesModel
    readonly property bool byName: Plasmoid.configuration.allByName
    // What the arrow keys are on.
    property Item current: null
    // Where that is, to find it again when KDE reloads its list of apps.
    property var spot: null
    // A longer list in place of the page: { title, model, details }.
    property var listing: null
    readonly property Item page: searching ? results : listing ? listPage : home

    Layout.preferredWidth: Math.min(834, Screen.width - 24) - 2 * edge
    Layout.minimumWidth: Layout.preferredWidth
    Layout.maximumWidth: Layout.preferredWidth
    // Leaves room for the taskbar and a gap above on small screens.
    Layout.preferredHeight: Math.min(866, Screen.height - 48 - 24) - 2 * edge
    Layout.minimumHeight: Layout.preferredHeight
    Layout.maximumHeight: Layout.preferredHeight
    focus: true

    onPageChanged: forget()
    onCurrentChanged: if (!current && spot) Qt.callLater(restore)

    Colours {
        id: colours
    }

    PopupMenu {
        id: popup
    }

    function close() {
        applet.expanded = false;
    }

    function forget() {
        spot = null;
        current = null;
    }

    function restore() {
        if (!current && spot) current = places().find(place => Math.hypot(place.x - spot.x, place.y - spot.y) < 4)?.item ?? null;
    }

    function reset() {
        search.text = "";
        listing = null;
        forget();
        home.contentY = 0;
        search.forceActiveFocus();
    }

    function showList(title, model, details) {
        listing = { title, model, details };
        search.forceActiveFocus();
    }

    function launch(model, index) {
        if (model && index >= 0 && index < model.count) {
            model.trigger(index, "", null);
            close();
        }
    }

    function showActions(entry, x, y) {
        const { model, source, index } = entry;
        const id = model.favoriteId;
        const items = [];
        const add = list => Array.from(list ?? []).map(action => ({
            text: action.text,
            icon: action.icon,
            enabled: action.enabled,
            checkable: action.checkable,
            checked: action.checked,
            separator: action.type === "separator",
            title: action.type === "title",
            items: action.subActions ? add(action.subActions) : [],
            run: () => {
                if (source.trigger(index, action.actionId, action.actionArgument))
                    close();
            }
        }));
        if (id && pins.enabled) {
            if (pins.isFavorite(id)) {
                if (source === pins && index > 0)
                    items.push({ text: i18n("Move to front"), icon: "go-first", run: () => pins.moveRow(index, 0) });
                items.push({ text: i18n("Unpin from Start"), icon: "window-unpin", run: () => pins.removeFavorite(id) });
            } else {
                items.push({ text: i18n("Pin to Start"), icon: "window-pin", run: () => pins.addFavorite(id) });
            }
        }
        const own = model.hasActionList ? add(model.actionList) : [];
        if (items.length && own.length)
            items.push({ separator: true });
        items.push(...own);
        if (items.length)
            popup.open(entry, x, y, items);
    }

    /** KDE's lock, sleep, restart and similar actions, by name. */
    function systemItems(names) {
        const model = applet.system;
        const found = {};
        for (let row = 0; row < systemRows.count; row++) {
            const item = systemRows.objectAt(row);
            found[item.model.favoriteId] = { text: item.model.display, icon: item.model.decoration, run: () => {
                close();
                model.trigger(row, "", null);
            } };
        }
        return names.filter(name => found[name]).map(name => found[name]);
    }

    /** Everything on the current page that the arrow keys can reach, with its place. */
    function places() {
        const found = [];
        const look = item => {
            if (!item.visible) return;
            if (item.reachable) {
                const { x, y } = item.mapToItem(page.contentItem ?? page, item.width / 2, item.height / 2);
                found.push({ item, x, y });
            }
            for (const child of item.children) look(child);
        };
        look(page);
        return found;
    }

    function move(key) {
        restore();
        const all = places();
        const from = all.find(place => place.item === current);
        if (!from) {
            // Search opens the first result anyway, so down goes to the second.
            all.sort((a, b) => a.y - b.y || a.x - b.x);
            current = all[searching && key === Qt.Key_Down && all.length > 1 ? 1 : 0]?.item ?? null;
        } else {
            const across = key === Qt.Key_Left || key === Qt.Key_Right;
            const sign = key === Qt.Key_Left || key === Qt.Key_Up ? -1 : 1;
            let best = null;
            let least = Infinity;
            for (const to of all) {
                const ahead = sign * (across ? to.x - from.x : to.y - from.y);
                const aside = Math.abs(across ? to.y - from.y : to.x - from.x);
                if (ahead < 2 || (across && aside > 8)) continue;
                // The nearest row first, then the nearest in it.
                const distance = across ? ahead : ahead * 10000 + aside;
                if (distance < least) {
                    least = distance;
                    best = to.item;
                }
            }
            if (best) current = best;
        }
        if (!current) return;
        reveal(current);
        spot = places().find(place => place.item === current);
    }

    function reveal(item) {
        let view = item.parent;
        while (view && !(view instanceof Flickable && view.interactive)) view = view.parent;
        if (!view) return;
        const top = item.mapToItem(view.contentItem, 0, 0).y;
        const end = view.originY + view.contentHeight - view.height;
        const wanted = Math.max(top + item.height + 24 - view.height, Math.min(view.contentY, top - 24));
        view.contentY = Math.max(view.originY, Math.min(end, wanted));
    }

    Instantiator {
        id: systemRows
        model: root.applet.system
        delegate: QtObject {
            required property var model
        }
    }

    Connections {
        target: root.applet

        function onExpandedChanged() {
            if (root.applet.expanded) {
                root.applet.recent.refresh();
                root.reset();
            } else {
                // Forget the search, so results don't flash up next time.
                root.applet.results.query = "";
            }
        }
    }

    Connections {
        target: root.applet.apps

        function onRefreshed() {
            // The old category models are gone.
            root.listing = null;
            allApps.model = root.applet.apps.modelForRow(0);
        }
    }

    Component.onCompleted: {
        applet.apps.refresh();
        reset();
    }

    component Heading: Label {
        x: 63
        height: 32
        verticalAlignment: Text.AlignVCenter
        size: 14
        font.weight: Font.DemiBold
    }

    /** The button at the right of a heading. */
    component Corner: FlatButton {
        anchors.right: parent.right
        anchors.rightMargin: 50
        height: 32
        size: 14
    }

    Item {
        id: frame
        anchors.fill: parent
        anchors.margins: 1 - root.edge

        // Everything here is see-through, so that the popup's own background,
        // which is blurred glass where KDE can blur, shows through.
        Rectangle {
            anchors.fill: parent
            radius: colours.radius
            color: colours.startTint
        }

        // --- Search -----------------------------------------------------------

        Rectangle {
            id: header
            width: parent.width
            height: 64
            topLeftRadius: colours.radius
            topRightRadius: colours.radius
            color: colours.startBand

            Rectangle {
                y: 63
                width: parent.width
                height: 1
                color: colours.startLine
            }

            Rectangle {
                x: 32
                y: 16
                width: parent.width - 64
                height: 32
                radius: 16
                color: colours.startField
                border.color: colours.startFieldStroke

                Kirigami.Icon {
                    x: 13
                    anchors.verticalCenter: parent.verticalCenter
                    width: 22
                    height: 22
                    source: "search-symbolic"
                    color: colours.accent
                    isMask: true
                }

                TextInput {
                    id: search
                    anchors {
                        fill: parent
                        leftMargin: 44
                        rightMargin: 16
                    }
                    focus: true
                    clip: true
                    verticalAlignment: TextInput.AlignVCenter
                    color: colours.text
                    selectionColor: colours.accent
                    selectedTextColor: colours.accentText
                    selectByMouse: true
                    font.family: hint.font.family
                    font.pixelSize: 14
                    renderType: TextInput.NativeRendering
                    Accessible.name: hint.text
                    Accessible.role: Accessible.EditableText
                    onTextChanged: {
                        root.applet.results.query = text;
                        root.forget();
                    }

                    Keys.onPressed: event => {
                        event.accepted = true;
                        switch (event.key) {
                        case Qt.Key_Left:
                        case Qt.Key_Right:
                            if (root.searching) event.accepted = false;
                            else root.move(event.key);
                            break;
                        case Qt.Key_Up:
                        case Qt.Key_Down:
                            root.move(event.key);
                            break;
                        case Qt.Key_Return:
                        case Qt.Key_Enter:
                            if (root.current) root.current.open();
                            else if (root.searching) root.launch(results.model, 0);
                            break;
                        case Qt.Key_Menu:
                            if (root.current?.source) root.showActions(root.current, 24, 24);
                            break;
                        case Qt.Key_Escape:
                            if (search.text) search.text = "";
                            else if (root.listing) root.listing = null;
                            else root.close();
                            break;
                        default:
                            event.accepted = false;
                        }
                    }

                    Label {
                        id: hint
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !search.text
                        size: 14
                        color: colours.startHint
                        text: i18n("Search for apps, settings, and documents")
                    }
                }
            }
        }

        // --- The page ---------------------------------------------------------

        Flickable {
            id: home
            anchors {
                top: header.bottom
                bottom: footer.top
                left: parent.left
                right: parent.right
            }
            visible: !root.searching && !root.listing
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentHeight: everything.y + everything.height + 24
            Controls.ScrollBar.vertical: ScrollLine {}
            WheelScroll { view: home }

            Heading {
                y: 22
                text: i18n("Pinned")
            }

            // Places its tiles itself: a Grid moves them after they appear, which
            // can leave the wrong one highlighted under the pointer.
            Item {
                id: pinned
                readonly property int columns: Math.floor((home.width - 64) / 96)
                x: 32
                y: 62
                height: Math.ceil(pinnedApps.count / columns) * 84

                Repeater {
                    id: pinnedApps
                    model: root.pins

                    Entry {
                        menu: root
                        source: root.pins
                        kind: Entry.Tile
                        x: index % pinned.columns * 96
                        y: Math.floor(index / pinned.columns) * 84
                        width: 96
                        height: 84
                    }
                }
            }

            Label {
                id: noPins
                visible: pinnedApps.count === 0
                x: 64
                y: 78
                color: colours.textSecondary
                text: i18n("Right-click an app and choose Pin to Start to add it here.")
            }

            Heading {
                id: recommended
                visible: recentApps.count > 0
                // Moves up when there is one row of pinned apps, as in Windows.
                y: pinned.y + Math.max(84, pinned.height) + 32
                text: i18n("Recommended")
            }

            Corner {
                visible: recentApps.count > recent.columns * 2
                y: recommended.y
                text: i18n("Show all")
                arrow: "go-next-symbolic"
                onClicked: root.showList(i18n("Recommended"), root.applet.recent, true)
            }

            Grid {
                id: recent
                visible: recommended.visible
                x: 32
                y: recommended.y + 42
                columns: Math.max(1, Math.floor((home.width - 64) / 256))

                Repeater {
                    id: recentApps
                    model: root.applet.recent

                    Item {
                        id: cell

                        required property int index
                        required property var model

                        visible: index < recent.columns * 2
                        width: 256
                        height: 56

                        Entry {
                            x: 20
                            width: 236
                            height: 56
                            menu: root
                            source: root.applet.recent
                            index: cell.index
                            model: cell.model
                            iconSize: 32
                            detail: cell.model.description ?? ""
                        }
                    }
                }
            }

            Heading {
                id: allHeading
                y: (recommended.visible ? recent.y + recent.height : pinned.y + Math.max(84, pinned.height)) + 30
                text: i18n("All")
            }

            Corner {
                id: viewButton
                y: allHeading.y
                text: i18n("View: %1", root.byName ? i18n("Name list") : i18n("Category"))
                arrow: "go-down-symbolic"
                onClicked: {
                    const choose = byName => () => Plasmoid.configuration.allByName = byName;
                    popup.open(viewButton, 0, height, [
                        { text: i18n("Category"), checkable: true, checked: !root.byName, run: choose(false) },
                        { text: i18n("Name list"), checkable: true, checked: root.byName, run: choose(true) }
                    ]);
                    search.forceActiveFocus();
                }
            }

            Item {
                id: everything
                y: allHeading.y + 42
                width: parent.width
                height: root.byName ? allApps.height : cards.height

                Grid {
                    id: cards
                    visible: !root.byName
                    x: 64
                    columns: Math.max(1, Math.floor((home.width - 100) / 183))
                    columnSpacing: 27

                    Repeater {
                        model: root.applet.apps

                        // The first row is all apps together.
                        Loader {
                            required property int index
                            required property var model
                            readonly property var apps: index > 0 ? root.applet.apps.modelForRow(index) : null

                            active: (apps?.count ?? 0) > 0
                            visible: active
                            sourceComponent: Category {
                                menu: root
                                title: model.display
                                apps: parent.apps
                            }
                        }
                    }
                }

                AppList {
                    id: allApps
                    visible: root.byName
                    menu: root
                    x: 52
                    width: parent.width - 104
                    height: contentHeight
                    interactive: false
                }
            }
        }

        // --- A longer list ------------------------------------------------------

        Item {
            id: listPage
            anchors.fill: home
            visible: !root.searching && root.listing !== null

            Heading {
                y: 22
                text: root.listing?.title ?? ""
            }

            Corner {
                y: 22
                text: i18n("Back")
                onClicked: {
                    root.listing = null;
                    search.forceActiveFocus();
                }
            }

            AppList {
                menu: root
                x: 52
                y: 62
                width: parent.width - x - 4
                height: parent.height - y
                model: root.listing?.model ?? null
                details: root.listing?.details ?? false
            }
        }

        // --- Search results -----------------------------------------------------

        AppList {
            id: results
            anchors.fill: home
            anchors.leftMargin: 52
            anchors.topMargin: 16
            anchors.rightMargin: 4
            visible: root.searching
            menu: root
            model: root.applet.results.count ? root.applet.results.modelForRow(0) : null
            details: true
            openFirst: true
        }

        Label {
            visible: root.searching && results.count === 0
            anchors.horizontalCenter: parent.horizontalCenter
            y: home.y + 80
            size: 14
            color: colours.textSecondary
            text: i18n("No results")
        }

        // --- You, and power -------------------------------------------------------------

        Rectangle {
            id: footer
            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
            }
            height: 64
            color: colours.startBand
            bottomLeftRadius: colours.radius
            bottomRightRadius: colours.radius

            Rectangle {
                width: parent.width
                height: 1
                color: colours.startLine
            }

            KCoreAddons.KUser {
                id: user
            }

            FlatButton {
                id: userButton
                spacing: 12
                x: 52
                anchors.verticalCenter: parent.verticalCenter
                height: 40
                text: user.fullName || user.loginName
                onClicked: popup.openAbove(userButton, [
                    { text: i18n("Change account settings"), icon: "user-identity", run: () => {
                        root.close();
                        Qt.openUrlExternally("systemsettings:kcm_users");
                    } },
                    ...root.systemItems(["lock-screen", "switch-user", "logout"])
                ])

                content: Rectangle {
                    width: 32
                    height: 32
                    radius: 16
                    color: colours.accent

                    Label {
                        anchors.centerIn: parent
                        visible: face.status !== Image.Ready
                        size: 14
                        color: colours.accentText
                        text: userButton.text.charAt(0).toUpperCase()
                    }

                    Kirigami.ShadowedImage {
                        id: face
                        anchors.fill: parent
                        radius: 16
                        visible: status === Image.Ready
                        color: "transparent"
                        source: user.faceIconUrl
                        sourceSize: Qt.size(64, 64)
                        fillMode: Image.PreserveAspectCrop
                    }
                }
            }

            FlatButton {
                id: powerButton
                anchors.right: parent.right
                anchors.rightMargin: 52
                anchors.verticalCenter: parent.verticalCenter
                width: 40
                height: 40
                icon: "system-shutdown-symbolic"
                iconSize: 22
                name: i18n("Power")
                onClicked: popup.openAbove(powerButton, root.systemItems(["lock-screen", "suspend", "hibernate", "reboot", "shutdown"]))
            }
        }
    }
}

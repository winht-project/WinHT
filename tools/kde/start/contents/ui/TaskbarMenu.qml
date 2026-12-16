import QtQuick
import QtQuick.Effects
import QtCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support

/*
 * Windows 11's right-click menu for the taskbar: Task Manager and Taskbar
 * settings. KDE's panel is built into Plasma, so the Start button, which sits
 * on it, adds a right-click handler to the panel and draws the menu in a popup
 * window of its own, as the desktop's menu does.
 * Right-clicks on window buttons and tray icons still open their own menus.
 * taskbar.sh turns KDE's own menu off for plain right-clicks, as it would
 * open on top of this one, and moves it to Shift + right-click. KDE's
 * Add or Manage Widgets and Show Panel Configuration are also here when
 * "Show all options in right-click menus" is on in WinHT's Settings, and
 * Settings > Personalization > Taskbar > Edit the taskbar edits the taskbar.
 */
Item {
    id: menu
    property Item applet         // the Start button, to tell its right-clicks apart
    property var startActions: []    // its own menu entries, from main.qml
    property Item panel: null    // the panel's root item, once found
    property var entries: []
    property point at            // where the menu's top left goes, in screen pixels
    property rect room           // where its popup may go: the screen without the taskbar

    visible: false

    readonly property bool dark: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Dark
    readonly property color fill: dark ? "#2c2c2c" : "#f9f9f9"
    readonly property color edge: dark ? "#3d3d3d" : "#d4d4d4"
    readonly property color ink: dark ? "#ffffff" : "#1a1a1a"
    readonly property color hover: dark ? "#0fffffff" : "#0a000000"
    readonly property color divider: dark ? "#3a3a3a" : "#e5e5e5"
    // WinHT's accent, as the Start menu uses: Plasma's highlight colour is black here.
    readonly property color accent: colours.accent
    Colours { id: colours; dark: menu.dark }
    // Room around the menu for its shadow.
    readonly property int margin: 16
    readonly property int menuWidth: Math.max(170, Math.ceil(Math.max(...entries.map(each => each.line ? 0 : metrics.advanceWidth(each.label)), 0)) + (entries.some(each => each.mark !== undefined) ? 28 : 0) + 43 + 24)
    readonly property int menuHeight: 8 + entries.reduce((sum, each) => sum + (each.line ? 9 : 32), 0)

    FontMetrics {
        id: metrics
        font.family: Kirigami.Theme.defaultFont.family
        font.pixelSize: 14
    }

    // WinHT's shared settings, which the Settings app writes.
    Settings {
        id: shared
        location: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/winht/settings.ini"
    }

    P5Support.DataSource {
        id: shell
        engine: "executable"
        onNewData: source => disconnectSource(source)
    }
    function run(command) { shell.connectSource(command); }

    function taskManager() {
        run('for t in plasma-systemmonitor ksysguard; do if command -v "$t" >/dev/null; then setsid "$t" >/dev/null 2>&1 & break; fi; done');
    }
    function taskbarSettings() {
        run('s="${XDG_DATA_HOME:-$HOME/.local/share}/winht-settings/settings.py"; if [ -f "$s" ]; then set -- python3 "$s" taskbar; else set -- systemsettings; fi; setsid "$@" >/dev/null 2>&1 &');
    }

    // The panel's root item is the one that opens KDE's menu. The Start button
    // is put on the panel after it is made, so this looks until it is there.
    function findPanel() {
        for (let item = applet ? applet.parent : null; item; item = item.parent) {
            if (typeof item.openContextMenu === "function") {
                panel = item;
                catcher.createObject(item);
                return true;
            }
        }
        return false;
    }
    Timer {
        id: finder
        property int tries: 0
        interval: 500
        repeat: true
        running: !menu.panel && tries < 120
        onTriggered: if (menu.findPanel() || ++tries >= 120) stop()
    }
    Component.onCompleted: findPanel()

    // Takes right-clicks on the panel. It is on the panel's root item, so it
    // only sees the right-clicks nothing on the panel took for itself, and
    // window buttons', which only watch: taking those stops their menu, so
    // this opens it for them.
    Component {
        id: catcher
        TapHandler {
            acceptedButtons: Qt.RightButton
            // Shift + right-click is KDE's menu.
            acceptedModifiers: Qt.NoModifier
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
            gesturePolicy: TapHandler.WithinBounds
            enabled: !(Plasmoid.containment?.userConfiguring ?? false) && !(Plasmoid.containment?.corona?.editMode ?? false)
            onPressedChanged: if (pressed) menu.pressed(parent, point.position)
        }
    }

    function pressed(root, place) {
        const chain = [root];
        for (let item = root, p = place; ;) {
            const child = item.childAt(p.x, p.y);
            if (!child) break;
            p = item.mapToItem(child, p.x, p.y);
            item = child;
            chain.push(item);
        }
        // A window button has its own menu.
        const task = chain.find(item => typeof item.showContextMenu === "function");
        if (task) {
            Qt.callLater(() => task.model?.IsLauncher ? task.showContextMenu({showAllPlaces: true}) : task.showContextMenu());
            return;
        }

        // With "Show all options in right-click menus" on, KDE's own entries too.
        shared.sync();
        const kde = String(shared.value("menus/full_menus", false)) === "true"
            ? ["add widgets", "configure"].map(name => Plasmoid.containment.internalAction(name)).filter(action => action && action.enabled)
            : [];
        const onStart = applet && chain.includes(applet);
        entries = (onStart ? startActions.concat([{line: true}]) : []).concat([
            {label: "Task Manager", glyph: "task-manager", run: taskManager},
            {label: "Taskbar settings", glyph: "gear", run: taskbarSettings}
        ]).concat(kde.length ? [{line: true}] : []).concat(kde.map(action => ({label: action.text.replace(/&/g, ""), glyph: "edit", run: () => action.trigger()})));

        // Above the taskbar, where the click was, kept on the screen.
        const host = root.Window.window;
        const screen = host.screen ? host.screen.geometry : Qt.rect(0, 0, 1e6, 1e6);
        const below = Plasmoid.location === PlasmaCore.Types.TopEdge;
        const above = Plasmoid.location === PlasmaCore.Types.BottomEdge;
        const panelBottom = host.y + host.height;
        room = below ? Qt.rect(screen.x, panelBottom, screen.width, screen.y + screen.height - panelBottom)
            : above ? Qt.rect(screen.x, screen.y, screen.width, host.y - screen.y)
            : screen;
        const left = room.x, right = room.x + room.width, top = room.y, bottom = room.y + room.height;
        const spot = root.mapToItem(null, place.x, place.y);
        const x = Math.max(left + 4, Math.min(host.x + spot.x, right - 4 - menuWidth));
        const y = below ? panelBottom + 4 : host.y - 4 - menuHeight;
        at = Qt.point(Math.round(x), Math.round(Math.max(top, Math.min(y, bottom - menuHeight))));
        popup.transientParent = host;
        popup.visible = true;
        stage.forceActiveFocus();
    }

    function close() { popup.visible = false; }

    function choose(entry) {
        close();
        entry.run();
    }

    function glyph(name) {
        if (!name || !glyphs[name]) return "";
        // SVG wants rgb(), not Qt's #aarrggbb.
        const css = c => `rgb(${Math.round(c.r * 255)},${Math.round(c.g * 255)},${Math.round(c.b * 255)})`;
        const shapes = glyphs[name].replace(/"F"/g, `"${css(ink)}"`).replace(/"A"/g, `"${css(accent)}"`);
        return "data:image/svg+xml," + encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16"><g fill="none" stroke-linecap="round" stroke-linejoin="round">${shapes}</g></svg>`);
    }

    // The popup has room around the menu for its shadow, cut off where it
    // would reach into the taskbar or past the screen's edge: KWin keeps
    // popups inside the area panels leave free and slides one that isn't,
    // which could move the menu up to 12px from where it belongs (up, or
    // right at the screen's left edge).
    // A press outside the popup makes the compositor close it.
    Window {
        id: popup
        flags: Qt.Popup | Qt.FramelessWindowHint | Qt.NoDropShadowWindowHint
        color: "transparent"
        x: Math.max(menu.room.x, menu.at.x - menu.margin)
        y: Math.max(menu.room.y, menu.at.y - menu.margin)
        width: Math.max(1, Math.min(menu.room.x + menu.room.width, menu.at.x + menu.menuWidth + menu.margin) - x)
        height: Math.max(1, Math.min(menu.room.y + menu.room.height, menu.at.y + menu.menuHeight + menu.margin) - y)

        Item {
            id: stage
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: menu.close()

            // The shadow's edge.
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: menu.close()
            }

            Item {
                id: box
                x: menu.at.x - popup.x
                y: menu.at.y - popup.y
                width: menu.menuWidth
                height: menu.menuHeight
                readonly property bool marks: menu.entries.some(each => each.mark !== undefined)

                RectangularShadow {
                    anchors.fill: parent
                    radius: 8
                    offset.y: 4
                    blur: 16
                    spread: -4
                    color: Qt.rgba(0, 0, 0, menu.dark ? 0.5 : 0.26)
                }
                Rectangle {
                    anchors.fill: parent
                    radius: 8
                    color: menu.fill
                    border.color: menu.edge
                }
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

                Column {
                    y: 4
                    width: parent.width
                    Repeater {
                        model: menu.entries
                        delegate: Item {
                            id: row
                            required property var modelData
                            readonly property var entry: modelData
                            readonly property int shift: box.marks ? 28 : 0
                            width: box.width
                            height: entry.line ? 9 : 32

                            Rectangle {
                                visible: !!row.entry.line
                                y: 4; width: parent.width; height: 1
                                color: menu.divider
                            }
                            Rectangle {
                                visible: !row.entry.line
                                x: 5; y: 2; width: parent.width - 10; height: parent.height - 4
                                radius: 4
                                color: area.containsMouse ? menu.hover : "transparent"
                            }
                            Image {
                                x: 15; anchors.verticalCenter: parent.verticalCenter
                                width: 16; height: 16; sourceSize: Qt.size(Math.ceil(16 * Screen.devicePixelRatio), Math.ceil(16 * Screen.devicePixelRatio))
                                source: menu.glyph(row.entry.mark)
                            }
                            Image {
                                x: 15 + row.shift; anchors.verticalCenter: parent.verticalCenter
                                width: 16; height: 16; sourceSize: Qt.size(Math.ceil(16 * Screen.devicePixelRatio), Math.ceil(16 * Screen.devicePixelRatio))
                                source: menu.glyph(row.entry.glyph)
                            }
                            Text {
                                visible: !row.entry.line
                                x: 43 + row.shift
                                width: row.width - x - 12
                                height: parent.height
                                verticalAlignment: Text.AlignVCenter
                                elide: Text.ElideRight
                                text: row.entry.label ?? ""
                                color: menu.ink
                                font: metrics.font
                            }
                            MouseArea {
                                id: area
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                enabled: !row.entry.line
                                onClicked: menu.choose(row.entry)
                            }
                        }
                    }
                }
            }
        }
    }

    // Line icons on a 16px grid, as in the desktop's menu. F is the text's
    // colour and A the accent's.
    readonly property var glyphs: ({
        "task-manager": '<rect stroke="F" x="1.5" y="2.5" width="13" height="11" rx="1.5"/><path stroke="A" d="M3.5 8.5h2l1.5-3 2 5 1.5-2h2"/>',
        "gear": '<circle stroke="A" cx="8" cy="8" r="2.3"/><path stroke="F" d="M6.7 1.5h2.6l.5 1.9 1.5.9 1.9-.6 1.3 2.3-1.4 1.3v1.4l1.4 1.3-1.3 2.3-1.9-.6-1.5.9-.5 1.9H6.7l-.5-1.9-1.5-.9-1.9.6L1.5 10l1.4-1.3V7.3L1.5 6l1.3-2.3 1.9.6 1.5-.9z"/>',
        "labels": '<rect stroke="F" x="1.5" y="5.5" width="13" height="5" rx="1"/><path stroke="A" d="M4 8h5"/>',
        "edit": '<path stroke="F" d="M10.5 2.5l3 3-8 8h-3v-3z"/><path stroke="A" d="M9 4l3 3"/>',
        "check": '<path stroke="F" d="m3 8.5 3.3 3.3L13 4.8"/>'
    })
}

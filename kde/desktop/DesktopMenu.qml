import QtQuick
import QtQuick.Effects
import QtCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support

/*
 * Windows 11's right-click menu for the desktop. patch.sh adds this file to a
 * copy of Plasma's desktop, whose FolderView.qml makes one for each right-click
 * on empty space. The desktop is a window below every other one, so the menu
 * is drawn in a popup window of its own that covers the desktop, the way KDE's
 * own menus open above other windows.
 * "Show more options", or Shift + right-click, opens KDE's own menu, as does
 * every right-click when "Show all options in right-click menus" is on in
 * WinHT's Settings.
 */
Item {
    id: menu
    property Item folder     // the desktop's FolderView
    property var model       // its FolderModel
    property var config      // the desktop's settings (Plasmoid.configuration)
    property point place     // the right-click, in this item's parent
    property string kind: "" // "recycle-bin" for the Recycle Bin's own menu
    property var opened: null    // the entry whose smaller menu is open

    anchors.fill: parent
    z: 100000
    visible: false
    focus: true

    readonly property bool dark: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Dark
    readonly property color fill: dark ? "#2c2c2c" : "#f9f9f9"
    readonly property color edge: dark ? "#3d3d3d" : "#d4d4d4"
    readonly property color ink: dark ? "#ffffff" : "#1a1a1a"
    readonly property color soft: dark ? "#c5c5c5" : "#5f5f5f"
    readonly property color hover: dark ? "#0fffffff" : "#0a000000"
    readonly property color divider: dark ? "#3a3a3a" : "#e5e5e5"
    // WinHT's accent, as its Start menu uses; Plasma's highlight colour can read as black here.
    readonly property color accent: dark ? "#4cc2ff" : "#0067c0"

    // WinHT's shared settings, which the Settings app writes.
    Settings {
        id: shared
        location: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/winht/settings.ini"
    }

    P5Support.DataSource {
        id: shell
        engine: "executable"
        onNewData: source => {
            disconnectSource(source);
            menu.running -= 1;
            if (!menu.visible && menu.running === 0) Qt.callLater(menu.destroy);
        }
    }
    // The menu stays (hidden) until its commands have started, because
    // removing it stops them.
    property int running: 0
    function run(command) {
        running += 1;
        shell.connectSource(command);
    }

    readonly property string desktopFolder: 'd=$(xdg-user-dir DESKTOP 2>/dev/null); [ -d "$d" ] || d=$HOME/Desktop; '
    function settings(page, kde) {
        run(`s="\${XDG_DATA_HOME:-$HOME/.local/share}/winht-settings/settings.py"; if [ -f "$s" ]; then set -- python3 "$s" ${page}; else set -- systemsettings ${kde}; fi; setsid "$@" >/dev/null 2>&1 &`);
    }
    function terminal() {
        run(desktopFolder + 'cd "$d" 2>/dev/null || cd; t=$HOME/.local/bin/winht-terminal; [ -x "$t" ] || t=$(kreadconfig6 --group General --key TerminalApplication); setsid ${t:-konsole} >/dev/null 2>&1 &');
    }
    function textDocument() {
        run(desktopFolder + 'n="$d/New Text Document.txt"; i=2; while [ -e "$n" ]; do n="$d/New Text Document ($i).txt"; i=$((i + 1)); done; : >"$n"');
    }
    function setSort(mode) { config.sortMode = mode; }

    // KDE's own menu, where the right-click was. It opens only once this
    // menu's popup has gone: a menu opened while the popup still holds the
    // pointer is closed with it.
    function more() {
        for (let item = folder; item; item = item.parent) {
            if (typeof item.openContextMenu === "function") {
                kde.host = item;
                kde.at = parent.mapToGlobal(place.x, place.y);
                running += 1;    // keeps this item until then
                kde.start();
                return;
            }
        }
    }
    Timer {
        id: kde
        property var host
        property point at
        interval: 100
        onTriggered: {
            if (host) host.openContextMenu(at);
            menu.running -= 1;
            if (!menu.visible && menu.running === 0) Qt.callLater(menu.destroy);
        }
    }

    // The Recycle Bin's menu. The desktop has already selected it, so the
    // model's commands act on it.
    function recycleBinEntries() {
        const empty = model.action("emptyTrash");
        return [
            {label: "Open", glyph: "open", run: () => model.runSelected()},
            {label: "Empty Recycle Bin", glyph: "recycle-bin", off: !empty || !empty.enabled, run: () => empty.trigger()},
            {line: true},
            {label: "Properties", glyph: "properties", keys: "Alt+Enter", run: () => model.openPropertiesDialog()},
            {line: true},
            {label: "Show more options", glyph: "more-options", run: () => model.openContextMenu(folder, Qt.NoModifier)}
        ];
    }

    function entries() {
        if (kind === "recycle-bin") return recycleBinEntries();
        const undo = model.action("undo");
        const paste = model.action("paste");
        const size = config.iconSize, sort = config.sortMode;
        const sizes = [["Large icons", "view-large", 4], ["Medium icons", "view-medium", 2], ["Small icons", "view-small", 1]];
        const sorts = [["Name", 0], ["Size", 1], ["Item type", 6], ["Date modified", 2]];
        return [
            {label: "View", glyph: "grid", sub: sizes.map(([label, glyph, value]) => ({label: label, glyph: glyph, mark: size === value ? "dot" : "", run: () => config.iconSize = value})).concat([
                {line: true},
                {label: "Auto arrange icons", mark: sort !== -1 ? "check" : "", run: () => setSort(sort === -1 ? 0 : -1)}
            ])},
            {label: "Sort by", glyph: "sort", sub: sorts.map(([label, value]) => ({label: label, mark: sort === value ? "dot" : "", run: () => setSort(value)}))},
            {label: "Refresh", glyph: "refresh", run: () => model.refresh()},
            {line: true},
            {label: "Paste", glyph: "paste", keys: "Ctrl+V", hide: !paste || !paste.enabled, run: () => model.paste()},
            {label: undo && undo.enabled ? undo.text.replace(/&/g, "").replace(/:\s*/, " ") : "Undo", glyph: "undo", keys: "Ctrl+Z", off: !undo || !undo.enabled, run: () => model.undo()},
            {label: "New", glyph: "new", sub: [
                {label: "Folder", glyph: "folder", run: () => model.createFolder()},
                {line: true},
                {label: "Text Document", glyph: "text", run: textDocument}
            ]},
            {line: true},
            {label: "Display settings", glyph: "display", run: () => settings("display", "kcm_kscreen")},
            {label: "Personalize", glyph: "brush", run: () => settings("personalization", "kcm_wallpaper")},
            {line: true},
            {label: "Open in Terminal", glyph: "terminal", run: terminal},
            {line: true},
            {label: "Show more options", glyph: "more-options", run: more}
        ].filter(entry => !entry.hide);
    }

    property var mainEntries: []
    property var subEntries: []
    property point mainAt
    property point subAt
    property rect room           // the desktop's free area (no taskbar), in this item
    readonly property var widths: [268, 220]
    function heightOf(list) { return 8 + list.reduce((sum, each) => sum + (each.line ? 9 : 32), 0); }
    function area() { return folder.mapToItem(parent, 0, 0, folder.width, folder.height); }

    // Returns false, and goes away, when KDE's menu should open instead.
    function open() {
        shared.sync();
        if (String(shared.value("menus/full_menus", false)) === "true") {
            destroy();
            return false;
        }
        model.updateActions();
        mainEntries = entries();
        room = area();
        const width = widths[0], height = heightOf(mainEntries);
        let x = place.x, y = place.y;
        if (x + width > room.x + room.width) x = Math.max(room.x, x - width);
        if (y + height > room.y + room.height) y = Math.max(room.y, y - height);
        mainAt = Qt.point(Math.round(x), Math.round(y));
        visible = true;
        stage.forceActiveFocus();
        return true;
    }

    function close() {
        if (!visible) return;
        visible = false;
        if (running === 0) Qt.callLater(destroy);
    }

    function choose(entry) {
        entry.run();
        close();
    }

    function openSub(entry, row) {
        if (opened === entry) return;
        subEntries = entry.sub;
        const width = widths[1], height = heightOf(subEntries);
        const top = row.mapToItem(stage, 0, 0);
        let x = mainAt.x + widths[0] - 4;
        if (x + width > room.x + room.width) x = mainAt.x - width + 4;
        let y = top.y - 4;
        if (y + height > room.y + room.height) y = room.y + room.height - height;
        subAt = Qt.point(Math.round(x), Math.round(Math.max(room.y, y)));
        opened = entry;
    }

    function glyph(name, colour) {
        if (!name || !glyphs[name]) return "";
        const shapes = glyphs[name].replace(/"F"/g, `"${colour ?? ink}"`).replace(/"A"/g, `"${accent}"`).replace(/"B"/g, `"${fill}"`);
        return "data:image/svg+xml," + encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16"><g fill="none" stroke-linecap="round" stroke-linejoin="round">${shapes}</g></svg>`);
    }

    // The popup covers only the desktop's free area, not the taskbar: KWin
    // keeps popups inside that area, and slides a bigger one up until it fits,
    // which moved the whole menu up by the taskbar's height. The stage inside
    // it is shifted back, so places on the stage are the same as in this item.
    // It is shifted by where the popup really is, which KWin reports back, so
    // if KWin's free area is a little smaller than the desktop's (a floating
    // panel's gap, say) and it slides the popup, the menu still stays at the
    // pointer.
    // A press outside the popup (on the taskbar, say) makes the compositor
    // close it.
    Window {
        id: popup
        readonly property var host: menu.Window.window
        transientParent: host
        flags: Qt.Popup | Qt.FramelessWindowHint | Qt.NoDropShadowWindowHint
        color: "transparent"
        x: (host ? host.x : 0) + Math.round(menu.room.x)
        y: (host ? host.y : 0) + Math.round(menu.room.y)
        width: Math.max(1, Math.round(menu.room.width))
        height: Math.max(1, Math.round(menu.room.height))
        visible: menu.visible
        onVisibleChanged: if (!visible) menu.close()

        Item {
            id: stage
            x: (popup.host ? popup.host.x : 0) - popup.x
            y: (popup.host ? popup.host.y : 0) - popup.y
            width: menu.width
            height: menu.height
            focus: true
            Keys.onEscapePressed: menu.close()

            // A press anywhere else closes the menu.
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: menu.close()
            }

            // The menu, then the smaller one that View, Sort by and New open.
            Repeater {
                model: 2
                delegate: Item {
                    id: panel
                    required property int index
                    readonly property bool first: index === 0
                    readonly property var list: first ? menu.mainEntries : menu.subEntries
                    readonly property bool marks: list.some(each => each.mark !== undefined)
                    readonly property bool plain: !list.some(each => each.glyph)
                    visible: first || menu.opened !== null
                    x: first ? menu.mainAt.x : menu.subAt.x
                    y: first ? menu.mainAt.y : menu.subAt.y
                    width: menu.widths[index]
                    height: menu.heightOf(list)

                    RectangularShadow {
                        anchors.fill: parent
                        radius: 8
                        offset.y: 8
                        blur: 24
                        spread: -4
                        color: Qt.rgba(0, 0, 0, menu.dark ? 0.5 : 0.26)
                    }
                    Rectangle {
                        anchors.fill: parent
                        radius: 8
                        color: menu.fill
                        border.color: menu.edge
                    }
                    // Keeps presses on the menu's edges from closing it.
                    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

                    Column {
                        y: 4
                        width: parent.width
                        Repeater {
                            model: panel.list
                            delegate: Item {
                                id: row
                                required property var modelData
                                readonly property var entry: modelData
                                readonly property bool off: !!entry.off
                                readonly property int shift: panel.marks ? 28 : 0
                                width: panel.width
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
                                    color: !row.off && (area.containsMouse || (row.entry.sub && menu.opened === row.entry)) ? menu.hover : "transparent"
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
                                    opacity: row.off ? 0.4 : 1
                                }
                                Text {
                                    visible: !row.entry.line
                                    x: (panel.plain ? 15 : 43) + row.shift
                                    width: (keys.text ? keys.x : row.width - (row.entry.sub ? 30 : 8)) - x - 4
                                    height: parent.height
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideRight
                                    text: row.entry.label ?? ""
                                    color: menu.ink
                                    opacity: row.off ? 0.4 : 1
                                    font.family: Kirigami.Theme.defaultFont.family
                                    font.pixelSize: 14
                                }
                                Text {
                                    id: keys
                                    x: row.width - width - 16
                                    height: parent.height
                                    verticalAlignment: Text.AlignVCenter
                                    text: row.entry.keys ?? ""
                                    color: menu.soft
                                    opacity: row.off ? 0.4 : 1
                                    font.family: Kirigami.Theme.defaultFont.family
                                    font.pixelSize: 12
                                }
                                Image {
                                    x: row.width - 29; anchors.verticalCenter: parent.verticalCenter
                                    width: 13; height: 13; sourceSize: Qt.size(Math.ceil(13 * Screen.devicePixelRatio), Math.ceil(13 * Screen.devicePixelRatio))
                                    source: row.entry.sub ? menu.glyph("chevron-right", menu.soft) : ""
                                }
                                MouseArea {
                                    id: area
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    enabled: !row.off && !row.entry.line
                                    onContainsMouseChanged: {
                                        if (!containsMouse || !panel.first) return;
                                        if (row.entry.sub) menu.openSub(row.entry, row);
                                        else menu.opened = null;
                                    }
                                    onClicked: {
                                        if (row.entry.sub) menu.openSub(row.entry, row);
                                        else menu.choose(row.entry);
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Line icons from WinHT's File Explorer, on a 16px grid. F is the text's
    // colour and A the accent's.
    readonly property var glyphs: ({
        "grid": '<g stroke="F"><rect x="1.5" y="1.5" width="5" height="5" rx="1.2"/><rect x="9.5" y="1.5" width="5" height="5" rx="1.2"/><rect x="1.5" y="9.5" width="5" height="5" rx="1.2"/><rect x="9.5" y="9.5" width="5" height="5" rx="1.2"/></g>',
        "sort": '<path stroke="F" d="M4.5 13.5v-11M1.5 5.5l3-3 3 3"/><path stroke="F" d="M11.5 2.5v11M8.5 10.5l3 3 3-3"/>',
        "refresh": '<path stroke="F" d="M13.5 8a5.5 5.5 0 1 1-1.8-4.1M13.5 1.5v3.3h-3.3"/>',
        "paste": '<path stroke="F" d="M5 2.5H3A1.5 1.5 0 0 0 1.5 4v9A1.5 1.5 0 0 0 3 14.5h3M10 2.5h1A1.5 1.5 0 0 1 12.5 4"/><rect stroke="F" x="5" y="1.5" width="5" height="2.5" rx="1"/><rect stroke="A" x="8" y="7.5" width="6.5" height="7" rx="1"/>',
        "undo": '<path stroke="A" d="M2.5 2v5h5M2.8 6.7 6 3.8a4.7 4.7 0 0 1 6.6 6.7L8.5 14.5"/>',
        "new": '<circle stroke="F" cx="8" cy="8" r="7"/><path stroke="A" d="M8 4.8v6.4M4.8 8h6.4"/>',
        "folder": '<path stroke="F" d="M1.5 4A1.5 1.5 0 0 1 3 2.5h3l1.7 1.7H13A1.5 1.5 0 0 1 14.5 5.7V12a1.5 1.5 0 0 1-1.5 1.5H3A1.5 1.5 0 0 1 1.5 12z"/>',
        "text": '<path stroke="F" d="M3.5 1.5h6l3 3v10h-9zM9.5 1.5v3h3"/><path stroke="A" d="M5.5 8h5M5.5 10.5h5"/>',
        "display": '<rect stroke="F" x="1.5" y="2.5" width="13" height="9" rx="1.5"/><path stroke="A" d="M8 11.5v2.5M5 14.2h6"/>',
        "brush": '<path stroke="F" d="M13.9 2.1a1.4 1.4 0 0 0-2 0L6.5 7.5l2 2 5.4-5.4a1.4 1.4 0 0 0 0-2z"/><path stroke="A" d="M6.3 8.3c-1.8-.2-3.3 1-3.3 2.9 0 1.1-.6 2-1.5 2.6 2.8.8 6.7-.2 6.6-3.6"/>',
        "terminal": '<rect fill="F" x="1" y="2.5" width="14" height="11" rx="1.5"/><path stroke="B" d="m3.5 6 2 2-2 2M8 10.5h4"/>',
        "open": '<path stroke="F" d="M1.5 12V4A1.5 1.5 0 0 1 3 2.5h3l1.7 1.7H12A1.5 1.5 0 0 1 13.5 5.7v.8"/><path stroke="A" d="M1.5 12.5 3.6 7.6A1.5 1.5 0 0 1 5 6.7h9a1 1 0 0 1 .9 1.4l-2 4.6a1.5 1.5 0 0 1-1.4.8H2.5a1 1 0 0 1-1-1z"/>',
        "recycle-bin": '<path stroke="F" d="M1.5 3.5h13M6 3.5V2.3a.8.8 0 0 1 .8-.8h2.4a.8.8 0 0 1 .8.8v1.2M3 3.5l.9 9.6a1.5 1.5 0 0 0 1.5 1.4h5.2a1.5 1.5 0 0 0 1.5-1.4l.9-9.6"/><path stroke="A" d="M6.5 6.5v5M9.5 6.5v5"/>',
        "properties": '<path stroke="F" d="M10.2 1.8a3.8 3.8 0 0 0-4.6 4.9L1.9 10.4a1.4 1.4 0 0 0 0 2l1.7 1.7a1.4 1.4 0 0 0 2 0l3.7-3.7a3.8 3.8 0 0 0 4.9-4.6l-2.2 2.2-2.4-.4-.4-2.4z"/>',
        "more-options": '<path stroke="F" d="M6.5 2.5H4A2.5 2.5 0 0 0 1.5 5v7A2.5 2.5 0 0 0 4 14.5h7a2.5 2.5 0 0 0 2.5-2.5V9.5"/><path stroke="A" d="M9.5 1.5h5v5M14.5 1.5 7.5 8.5"/>',
        "view-large": '<rect stroke="F" x="2.5" y="3" width="11" height="9" rx="1.3"/><path stroke="F" d="M5 14.5h6"/>',
        "view-medium": '<rect stroke="F" x="3.5" y="3.5" width="9" height="7.5" rx="1.3"/><path stroke="F" d="M6 13.5h4"/>',
        "view-small": '<rect stroke="F" x="4.5" y="4.5" width="7" height="5.5" rx="1"/><path stroke="F" d="M6.5 12.5h3"/>',
        "chevron-right": '<path stroke="F" stroke-width="1.6" d="m6 4 4 4-4 4"/>',
        "check": '<path stroke="F" d="m3 8.5 3.3 3.3L13 4.8"/>',
        "dot": '<circle fill="F" cx="8" cy="8" r="2.5"/>'
    })
}

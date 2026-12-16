import QtQuick

// Everything the menus, the buttons and the keyboard can do, in one place.
QtObject {
    readonly property var act: app.explorer.actions
    readonly property var files: app.tab.model
    readonly property string place: app.tab.location
    readonly property bool folder: place.startsWith("/")
    readonly property bool writes: folder && !app.tab.searching && !app.tab.inBin
    readonly property bool chosen: app.folder && files.selectedCount > 0

    function cut() { if (chosen) act.copy(files.paths(), true); }
    function copy() { if (chosen) act.copy(files.paths(), false); }
    function paste() { if (writes && act.canPaste) act.paste(place); }
    function remove() { if (chosen) act.recycle(files.paths()); }
    function rename() { if (chosen && !app.tab.inBin) app.tab.renaming = files.first; }
    function create(kind) {
        const path = writes ? act.create(place, kind) : "";
        if (path) app.tab.renaming = path;
    }
    function properties(paths) {
        const list = paths ?? (chosen ? files.paths() : folder ? [place] : app.picked ? [app.picked] : []);
        if (list.length) app.openDialog("PropertiesWindow.qml", {facts: app.explorer.properties(list)});
    }
    function options() { app.openDialog("OptionsWindow.qml", {}); }

    function newMenu(old) {
        const list = [{label: "Folder", icon: "folder", run: () => create("folder")}];
        if (old) list.push({line: true});
        list.push({label: "Text Document", icon: "text-x-generic", run: () => create("text")});
        return list.concat(act.templates().map(each => ({label: each.name, icon: "text-x-generic", run: () => create(each.path)})));
    }
    function viewMenu() {
        const way = (name, label, number) => ({label: label, glyph: "view-" + name, keys: "Ctrl+Shift+" + number, mark: app.tab.view === name ? "dot" : "", run: () => app.tab.view = name});
        return [way("extra", "Extra large icons", 1), way("large", "Large icons", 2), way("medium", "Medium icons", 3), way("details", "Details", 6)];
    }
    function showMenu() {
        const tick = (name, label, value) => ({label: label, mark: value ? "check" : "", run: () => app.explorer.setOption(name, !value)});
        return viewMenu().concat([{line: true}, tick("extensions", "File name extensions", app.explorer.options.extensions), tick("hidden", "Hidden items", app.explorer.options.hidden)]);
    }
    function sortMenu() {
        const key = files.sortKey, down = files.sortDown;
        const by = (name, label) => ({label: label, mark: key === name ? "dot" : "", run: () => files.sortWith(name, down)});
        const way = (value, label) => ({label: label, mark: down === value ? "dot" : "", run: () => files.sortWith(key, value)});
        return [by("name", "Name"), by("date", "Date"), by("kind", "Type"), by("size", "Size"), {line: true}, way(false, "Ascending"), way(true, "Descending")];
    }
    function undoEntry() { return {label: "Undo " + act.undoName, glyph: "undo", keys: "Ctrl+Z", run: () => act.undo()}; }
    function pinEntry(path) {
        const state = app.explorer.pinState(path);
        return state ? [{label: state === "free" ? "Pin to Quick access" : "Unpin from Quick access", glyph: "pin-line", run: () => app.explorer.togglePin(path)}] : [];
    }

    // Right-clicking files (or the empty part of the folder, onFiles false). Shift, or the
    // "full menus" setting, opens what "Show more options" shows straight away, as Windows can.
    function rightClick(onFiles, shift) {
        if (shift || app.explorer.fullMenus) app.openMenu(onFiles ? oldFileMenu() : oldFolderMenu(), 233, true);
        else app.openMenu(onFiles ? fileMenu() : folderMenu(), 267, false);
    }

    // Right-clicking the empty part of a folder.
    function folderMenu() {
        const list = [{label: "View", glyph: "grid", sub: viewMenu(), room: 276}, {label: "Sort by", glyph: "sort", sub: sortMenu(), room: 138}, {line: true}];
        if (writes && act.canPaste) list.push({label: "Paste", glyph: "paste", keys: "Ctrl+V", run: paste});
        if (act.undoName) list.push(undoEntry());
        if (writes) list.push({label: "New", glyph: "new", sub: newMenu(false), room: 245});
        if (folder) list.push({label: "Properties", glyph: "wrench", keys: "Alt+Enter", run: () => properties([place])},
            {line: true}, {label: "Open in Terminal", glyph: "terminal", run: () => app.explorer.openTerminal(place)});
        return list.concat([{line: true}, {label: "Show more options", glyph: "more-options", run: () => app.openMenu(oldFolderMenu(), 233, true)}]);
    }
    function oldFolderMenu() {
        const list = [{label: "View", sub: viewMenu(), room: 250}, {label: "Sort by", sub: sortMenu(), room: 130}, {label: "Refresh", run: () => app.tab.refresh()}, {line: true},
            {label: "Paste", off: !(writes && act.canPaste), run: paste}];
        if (act.undoName) list.push({label: "Undo " + act.undoName, keys: "Ctrl+Z", run: () => act.undo()});
        if (!folder) return list;
        list.push({label: "Open in Terminal", glyph: "terminal", run: () => app.explorer.openTerminal(place)}, {line: true});
        if (writes) list.push({label: "New", sub: newMenu(true), room: 220}, {line: true});
        return list.concat([{label: "Properties", run: () => properties([place])}]);
    }

    // Right-clicking files.
    function fileMenu() {
        const paths = files.paths(), one = paths.length === 1, first = paths[0], isFolder = one && app.explorer.isFolder(first);
        const list = [{buttons: [{glyph: "cut", label: "Cut", run: cut}, {glyph: "copy", label: "Copy", run: copy}, {glyph: "rename", label: "Rename", off: !one || app.tab.inBin, run: rename},
            {glyph: "delete", label: "Delete", run: remove}]}, {line: true},
            {label: "Open", glyph: isFolder ? "folder" : "open", keys: "Enter", run: () => openAll(paths)}];
        if (isFolder) list.push({label: "Open in new tab", glyph: "open-tab", run: () => app.explorer.newTab(first)});
        else if (one) {
            const apps = app.explorer.appsFor(first);
            if (apps.length) list.push({label: "Open with", glyph: "open-with", room: 230, sub: apps.map(each => ({label: each.name, icon: each.icon, run: () => app.explorer.openWith(each.app, first)}))});
        }
        if (isFolder) list.push(...pinEntry(first));
        list.push({label: "Copy as path", glyph: "path", keys: "Ctrl+Shift+C", run: () => act.copyPaths(paths)},
            {label: "Properties", glyph: "wrench", keys: "Alt+Enter", run: () => properties(paths)});
        if (isFolder) list.push({line: true}, {label: "Open in Terminal", glyph: "terminal", run: () => app.explorer.openTerminal(first)});
        return list.concat([{line: true}, {label: "Show more options", glyph: "more-options", run: () => app.openMenu(oldFileMenu(), 233, true)}]);
    }
    // Right-clicking a folder or a recent file on Home.
    function placeMenu(path) {
        const isFolder = app.explorer.isFolder(path), list = [{label: "Open", glyph: isFolder ? "folder" : "open", keys: "Enter", run: () => app.tab.open(path)}];
        if (isFolder) list.push({label: "Open in new tab", glyph: "open-tab", run: () => app.explorer.newTab(path)}, ...pinEntry(path));
        else list.push({label: "Open file location", glyph: "folder", run: () => app.tab.go(path.slice(0, path.lastIndexOf("/")) || "/")});
        return list.concat([{label: "Copy as path", glyph: "path", run: () => act.copyPaths([path])}, {label: "Properties", glyph: "wrench", keys: "Alt+Enter", run: () => properties([path])}]);
    }
    function oldFileMenu() {
        const paths = files.paths(), one = paths.length === 1;
        return [{label: "Open", run: () => openAll(paths)}, {line: true}, {label: "Cut", run: cut}, {label: "Copy", run: copy}, {label: "Copy as path", run: () => act.copyPaths(paths)}, {line: true},
            {label: "Delete", run: remove}, {label: "Rename", off: !one || app.tab.inBin, run: rename}, {line: true}, {label: "Properties", run: () => properties(paths)}];
    }
    function openAll(paths) {
        if (paths.length === 1) app.tab.open(paths[0]);
        else for (const path of paths) if (app.explorer.isFolder(path)) app.explorer.newTab(path); else app.tab.open(path);
    }

    // The "..." button.
    function moreMenu() {
        const list = act.undoName ? [undoEntry(), {line: true}] : [];
        const target = chosen && files.selectedCount === 1 && app.explorer.isFolder(files.first) ? files.first : place;
        const pin = pinEntry(target);
        if (pin.length) list.push(...pin, {line: true});
        if (app.folder) list.push({label: "Select all", glyph: "select-all", run: () => files.selectAll()}, {label: "Select none", glyph: "grid", run: () => files.click(-1, false, false)},
            {label: "Invert selection", glyph: "invert", run: () => files.invert()}, {line: true});
        if (folder) list.push({label: "Properties", glyph: "wrench", run: () => properties()});
        return list.concat([{label: "Open in Dolphin", glyph: "open-with", run: () => app.explorer.openInDolphin(place)}, {label: "Options", glyph: "gear", run: options}]);
    }
}

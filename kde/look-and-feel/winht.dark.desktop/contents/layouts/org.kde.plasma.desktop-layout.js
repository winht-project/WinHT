// The desktop and panel that a WinHT global theme sets up if "Desktop and
// window layout" is ticked. tools/make-kde-theme.py adds kde/taskbar.js to the
// end. KDE's own panel template isn't used, because replacing its task manager
// while Plasma is still loading leaves the panel hidden.
var panel = new Panel;
panel.location = "bottom";
panel.addWidget("winht.start");
[
    "pager", "taskmanager", "marginsseparator",
    // Input methods, for the languages that KDE's panel has it for.
    /^(as|bn|bo|brx|doi|gu|hi|ja|kn|ko|kok|ks|lep|mai|ml|mni|mr|ne|or|pa|sa|sat|sd|si|ta|te|th|ur|vi|zh_CN|zh_TW)$/.test(languageId) ? "kimpanel" : "",
    "systemtray", "digitalclock"
].forEach(function (name) {
    if (name) panel.addWidget("org.kde.plasma." + name);
});

desktopsForActivity(currentActivity()).forEach(function (desktop) {
    desktop.wallpaperPlugin = "org.kde.image";
});

// Gives a panel window buttons with only icons, or with labels. Plasma has a
// task manager for each, so this swaps one for the other in the same place and
// keeps the pinned apps. Used by taskbar.js, and by the Start button's menu.
function taskButtons(bar, iconsOnly) {
    var wanted = iconsOnly ? "org.kde.plasma.icontasks" : "org.kde.plasma.taskmanager";
    var other = iconsOnly ? "org.kde.plasma.taskmanager" : "org.kde.plasma.icontasks";
    bar.widgets(other).forEach(function (widget) {
        widget.currentConfigGroup = ["General"];
        var launchers = widget.readConfig("launchers", "");
        var index = widget.index;
        widget.remove();
        var tasks = bar.addWidget(wanted);
        tasks.index = index;
        tasks.currentConfigGroup = ["General"];
        if (String(launchers)) tasks.writeConfig("launchers", launchers);
    });
    bar.widgets(wanted).forEach(function (widget) {
        widget.currentConfigGroup = ["General"];
        // As in Windows, icons combine an app's windows and labels don't.
        widget.writeConfig("groupingStrategy", iconsOnly ? 1 : 0);
        widget.writeConfig("maxStripes", 1);
        if (iconsOnly) {
            // Without this the buttons are too wide for their indicators.
            widget.writeConfig("iconSpacing", 0);
        } else {
            widget.writeConfig("maxTextLines", 1);
            widget.writeConfig("taskMaxWidth", 0);
        }
    });
}
// Lays out the panel at the bottom of the screen like WinHT's taskbar. Plasma
// runs this, not a browser: taskbar.sh sends it, and tools/make-kde-theme.py
// puts it in the global themes' own desktop layout, both after
// taskbar-buttons.js. taskbar.sh can set "buttons" to "icons" or "labels".
var bar = panels().filter(function (panel) { return panel.location === "bottom"; })[0];
if (!bar) {
    print("no panel");
} else {
    bar.floating = false;
    // Popups such as the Start menu sit a little above the taskbar.
    bar.floatingApplets = true;
    bar.height = 48;
    bar.opacity = "translucent";

    // Labels, unless icons were asked for now or the last time this ran.
    var choice = typeof buttons === "undefined" ? "" : buttons;
    var hadIcons = bar.widgets("winht.start").length > 0 && bar.widgets("org.kde.plasma.icontasks").length > 0;
    taskButtons(bar, choice === "icons" || (choice !== "labels" && hadIcons));

    // Use WinHT's Start menu in place of KDE's, with the same favourites.
    ["org.kde.plasma.kickoff", "org.kde.plasma.kicker"].forEach(function (type) {
        bar.widgets(type).forEach(function (widget) {
            var index = widget.index;
            var client = type + ".favorites.instance-" + widget.id;
            widget.remove();
            var start = bar.addWidget("winht.start");
            start.index = index;
            start.currentConfigGroup = ["General"];
            start.writeConfig("favoritesClient", client);
        });
    });

    // Windows 11 has no visible button for showing the desktop.
    bar.widgets("org.kde.plasma.showdesktop").forEach(function (widget) { widget.remove(); });

    bar.widgets().forEach(function (widget) {
        if (widget.type === "org.kde.plasma.digitalclock") {
            // 12px text, as in Windows, which is 9pt.
            widget.currentConfigGroup = ["Appearance"];
            widget.writeConfig("autoFontAndSize", false);
            widget.writeConfig("fontSize", 9);
            widget.writeConfig("fontWeight", 400);
        }
    });
    print("done");
}

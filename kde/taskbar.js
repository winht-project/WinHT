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

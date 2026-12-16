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

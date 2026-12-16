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


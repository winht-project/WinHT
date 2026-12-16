import QtQuick
import Qt.labs.folderlistmodel
import org.kde.plasma.workspace.dbus as DBus

// Asks Plasma for the first screen's wallpaper.
Item {
    id: root

    function ask() {
        DBus.SessionBus.asyncCall({
            service: "org.kde.plasmashell", path: "/PlasmaShell", iface: "org.kde.PlasmaShell",
            member: "wallpaper", arguments: [new DBus.uint32(0)], signature: "(u)"
        }, reply => use(reply.value), () => {});
    }

    function use(settings) {
        const image = String(settings?.Image || settings?.ImageDefault || "");
        if (!["org.kde.image", "org.kde.slideshow"].includes(String(settings?.wallpaperPlugin)) || !image) {
            Wallpaper.show("");
            return;
        }
        const url = image.startsWith("file:") ? image : "file://" + image.split("/").map(encodeURIComponent).join("/");
        if (/\.\w{3,4}$/.test(image)) {
            Wallpaper.show(url);
        } else {
            // One of KDE's, a folder with the picture in several sizes.
            files.folder = url.replace(/\/$/, "") + "/contents/images";
            files.pick();
        }
    }

    FolderListModel {
        id: files
        showDirs: false
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.avif", "*.jxl"]
        function pick() { if (status === FolderListModel.Ready && count > 0) Wallpaper.show(String(get(0, "fileUrl"))); }
        onStatusChanged: pick()
    }

    // Plasma starts after the windows' frames do.
    DBus.DBusServiceWatcher {
        busType: DBus.BusType.Session
        watchedService: "org.kde.plasmashell"
        onRegisteredChanged: if (registered) later.restart()
    }

    Timer {
        id: later
        interval: 3000
        onTriggered: root.ask()
    }
}

import QtQuick
import Qt.labs.folderlistmodel
import org.kde.plasma.workspace.dbus as DBus

// Asks Plasma for the desktop's wallpaper.
Item {
    id: root
    property string picture: ""

    function use(settings) {
        const image = String(settings?.Image || settings?.ImageDefault || "");
        if (!["org.kde.image", "org.kde.slideshow"].includes(String(settings?.wallpaperPlugin)) || !image) return;
        const url = image.startsWith("file:") ? image : "file://" + image.split("/").map(encodeURIComponent).join("/");
        if (/\.\w{3,4}$/.test(image)) picture = url;
        // One of KDE's, a folder with the picture in several sizes.
        else { files.folder = url.replace(/\/$/, "") + "/contents/images"; files.pick(); }
    }

    FolderListModel {
        id: files
        showDirs: false
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.avif", "*.jxl"]
        onStatusChanged: pick()
        function pick() {
            if (status !== FolderListModel.Ready) return;
            let best = -1, width = 0;
            for (let i = 0; i < count; i++) {
                const wide = parseInt(get(i, "fileName")) || 1;
                if (wide > width) { best = i; width = wide; }
            }
            if (best >= 0) root.picture = String(get(best, "fileUrl"));
        }
    }

    function ask() {
        DBus.SessionBus.asyncCall({
            service: "org.kde.plasmashell", path: "/PlasmaShell", iface: "org.kde.PlasmaShell",
            member: "wallpaper", arguments: [new DBus.uint32(0)], signature: "(u)"
        }, reply => root.use(reply.value), problem => console.warn("The desktop's wallpaper isn't known:", problem?.error?.message ?? ""));
    }

    // Plasma can be too busy to answer as the screen locks.
    Timer {
        property int tries: 0
        interval: 1500
        repeat: true
        triggeredOnStart: true
        running: root.picture === "" && tries < 8
        onTriggered: { tries++; root.ask(); }
    }
}

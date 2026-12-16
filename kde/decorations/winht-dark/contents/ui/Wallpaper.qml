pragma Singleton
import QtQuick

/*
 * The wallpaper's average colour, worked out once for every window's title bar.
 * Plasma.qml asks Plasma which picture it is, and Average.qml, in one of the
 * windows, reads a tiny copy of it. Both are loaded separately, so if something
 * they need is missing the title bars are plain grey instead of broken.
 */
Item {
    id: root

    readonly property color none: "#808080"
    property color average: none
    // The picture, and the window that is reading it.
    property string picture: ""
    property bool ready: true
    property Item reader: null
    property double asked: 0

    /** Looks for a new wallpaper, but not more often than every few seconds. */
    function check() {
        if (Date.now() - asked < 3000) return;
        asked = Date.now();
        plasma.item?.ask();
    }

    function show(path) {
        if (path === picture) return;
        picture = path;
        ready = path === "";
        if (ready) average = none;
    }

    /** Only one window needs to read the picture. */
    function offer(window) {
        if (!ready && !reader) reader = window;
    }

    function finish(colour) {
        average = colour;
        ready = true;
        reader = null;
    }

    Loader {
        id: plasma
        source: "Plasma.qml"
        onLoaded: root.check()
    }
}

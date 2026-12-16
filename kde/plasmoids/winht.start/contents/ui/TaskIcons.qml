import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.ksvg as KSvg

/**
 * Makes the taskbar's app icons 24px, as in Windows 11. Plasma rounds icons down
 * to its own sizes, so they would be 22px in the same space. Without labels, it
 * also makes each button 44px wide. Plasma's are 48px at the least, and 68px
 * when its own menu was used to switch to icons.
 *
 * Many of KDE's icons have an empty edge that Windows' don't, so they look
 * smaller. This measures each one, and makes what is drawn 24px. Apps with
 * several windows get a picture with a second card behind the first.
 *
 * There are no settings for that, so this looks for the task manager in the same
 * panel as the Start button and turns the rounding off. If a later Plasma moves
 * things around, it finds nothing to change.
 */
Item {
    id: root

    property Item tasks: null
    property int tries: 0

    /** A task manager was found, which shows only icons or labels too. */
    signal found(bool iconsOnly)

    opacity: 0
    enabled: false

    function find(item) {
        if ("iconsOnly" in item && "taskList" in item) return item;
        for (const child of item.children) {
            const match = find(child);
            if (match) return match;
        }
        return null;
    }

    function resize(item) {
        // The app's icon is in the box that lines it up. Others, such as the
        // sound icon, keep their size.
        if ("roundToIconSize" in item && item.parent && "adjustMargin" in item.parent) {
            item.roundToIconSize = false;
            // Windows doesn't light an icon up when you point at it.
            item.active = false;
            if (!icons.includes(item)) {
                icons.push(item);
                item.sourceChanged.connect(() => root.measure(item));
                item.Component.destruction.connect(() => {
                    if (!root) return;
                    root.icons = root.icons.filter(other => other !== item);
                    root.waiting = root.waiting.filter(other => other !== item);
                });
                measure(item);
            }
        }
        for (const child of item.children) resize(child);
    }

    // Icons already taken care of, those still to be measured, and how much
    // bigger each app's icon has to be.
    property var icons: []
    property var waiting: []
    property var sizes: ({})

    function app(icon) {
        return String(icon.parent?.parent?.model?.AppId ?? "");
    }

    function measure(icon) {
        if (app(icon) in sizes) grow(icon, sizes[app(icon)]);
        if (!waiting.includes(icon)) waiting.push(icon);
        next();
    }

    function next() {
        if (probe.icon || !waiting.length) return;
        probe.icon = waiting.shift();
        probe.source = probe.icon.source;
        settle.restart();
    }

    /** How much of the icon is drawn, from 0 to 1. Nothing is drawn if it's 0. */
    function measured(share) {
        const icon = probe.icon;
        probe.icon = null;
        if (icon && share > 0) {
            // An even size keeps the icon on whole pixels.
            const size = Math.max(24, Math.min(30, 2 * Math.floor(12 / share + 0.01)));
            if (app(icon)) sizes[app(icon)] = size;
            grow(icon, size);
        }
        next();
    }

    function grow(icon, size) {
        icon.anchors.margins = Qt.binding(() => -Math.round(Math.min(icon.parent?.width ?? 0, icon.parent?.height ?? 0) * (size - 24) / 48));
    }

    Kirigami.Icon {
        id: probe
        property Item icon: null
        width: 32
        height: 32
    }

    // Gives the icon time to load.
    Timer {
        id: settle
        interval: 150
        onTriggered: if (!probe.grabToImage(result => canvas.read(result))) root.measured(0);
    }

    Canvas {
        id: canvas

        property var grabbed: null

        width: 32
        height: 32
        renderTarget: Canvas.Image
        renderStrategy: Canvas.Immediate

        function read(result) {
            grabbed = result;
            loadImage(result.url);
            if (isImageLoaded(result.url)) requestPaint();
            else if (isImageError(result.url)) done(0);
        }

        function done(share) {
            const url = grabbed?.url;
            grabbed = null;
            if (url) unloadImage(url);
            root.measured(share);
        }

        onImageLoaded: if (grabbed) requestPaint()
        onPaint: {
            if (!grabbed || !isImageLoaded(grabbed.url)) return;
            const context = getContext("2d");
            context.clearRect(0, 0, 32, 32);
            context.drawImage(grabbed.url, 0, 0, 32, 32);
            const data = context.getImageData(0, 0, 32, 32).data;
            let left = 32, right = -1, top = 32, bottom = -1;
            for (let i = 0; i < 1024; i++) {
                // Not faint shadows.
                if (data[i * 4 + 3] < 110) continue;
                const x = i % 32, y = Math.floor(i / 32);
                left = Math.min(left, x); right = Math.max(right, x);
                top = Math.min(top, y); bottom = Math.max(bottom, y);
            }
            const share = Math.max(right - left + 1, bottom - top + 1, 0) / 32;
            Qt.callLater(done, share);
        }
    }

    // Says whether the Plasma style is one of WinHT's, which have more pictures
    // for buttons: for 44px ones, and for apps with several windows.
    KSvg.Svg {
        id: picture
        imagePath: "widgets/winht-narrow-tasks"
    }

    function image(task) {
        if (!picture.fromCurrentImageSet || !root.tasks || tasks.vertical) return "widgets/tasks";
        const narrow = tasks.iconsOnly && tasks.height === 48, group = task.model?.IsGroupParent === true;
        if (!narrow && !group) return "widgets/tasks";
        return "widgets/winht-" + (narrow ? "narrow-" : "") + (group ? "group-" : "") + "tasks";
    }

    // 44px on a 48px taskbar, and the same shape on others.
    function shape() {
        if (tasks.vertical) return;
        for (const task of tasks.taskList.children) {
            if (!("isIcon" in task && "inPopup" in task)) continue;
            if (tasks.iconsOnly) task.Layout.maximumWidth = Qt.binding(() => Math.round(root.tasks ? root.tasks.height * 44 / 48 : 44));
            const frame = Array.from(task.children).find(child => "basePrefix" in child && "imagePath" in child);
            if (frame) frame.imagePath = Qt.binding(() => root.image(task));
        }
    }

    function adjust() {
        tasks.transform = [nudge];
        resize(tasks.taskList);
        shape();
    }

    // The panel's gap after the Start button puts the first icon 46px from it.
    Translate {
        id: nudge
        x: root.tasks?.iconsOnly && !root.tasks.vertical ? -2 : 0
    }

    // Switching between icons and labels makes a new task manager.
    onTasksChanged: if (!tasks) tries = 0;

    Timer {
        interval: root.tries < 30 ? 500 : 30000
        running: !root.tasks
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.tries++;
            const panel = root.Window.window?.contentItem;
            const match = panel ? root.find(panel) : null;
            if (!match) return;
            root.tasks = match;
            root.adjust();
            root.found(match.iconsOnly);
        }
    }

    Connections {
        target: root.tasks?.taskList ?? null
        function onChildrenChanged() { Qt.callLater(() => { if (root.tasks) root.adjust(); }); }
    }
}

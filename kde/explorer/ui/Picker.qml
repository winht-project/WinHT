import QtQuick

// The mouse in a list of files: pick, open, scroll, and drag a box around several.
MouseArea {
    id: picker
    property Item view
    property var rowAt
    property var rowsIn
    property int over: -1
    property point start
    property bool dragging: false
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.BackButton | Qt.ForwardButton
    onExited: over = -1
    onPressed: mouse => {
        app.focusFiles();
        if (mouse.button === Qt.BackButton) { app.tab.back(); return; }
        if (mouse.button === Qt.ForwardButton) { app.tab.forward(); return; }
        if (mouse.button === Qt.RightButton) {
            const row = rowAt(mouse.x, mouse.y);
            if (row < 0 || !app.tab.model.isSelected(row)) app.tab.model.click(row, false, false);
            app.clicked = mapToItem(null, mouse.x, mouse.y);
            app.commands.rightClick(row >= 0, mouse.modifiers & Qt.ShiftModifier);
            return;
        }
        start = Qt.point(mouse.x, mouse.y + view.contentY);
        const row = rowAt(mouse.x, mouse.y);
        // One of several selected files: they may be about to be dragged, so
        // the others are only let go when the button is.
        held = row;
        waiting = row >= 0 && !mouse.modifiers && app.tab.model.isSelected(row);
        if (!waiting) app.tab.model.click(row, mouse.modifiers & Qt.ControlModifier, mouse.modifiers & Qt.ShiftModifier);
        picking = row < 0;
    }
    property bool picking: false
    property bool waiting: false
    property int held: -1
    onPositionChanged: mouse => {
        over = rowAt(mouse.x, mouse.y);
        if (!(pressedButtons & Qt.LeftButton)) return;
        const from = Qt.point(start.x, start.y - view.contentY);
        if (held >= 0 && app.tab.model.isSelected(held) && Math.abs(mouse.x - from.x) + Math.abs(mouse.y - from.y) > 8) {
            held = -1; waiting = false; over = -1;
            // Later, so that this press is over before the drag takes the mouse.
            Qt.callLater(() => { enabled = false; enabled = true; app.explorer.startDrag(app.tab.model.paths(), app.tab.model.firstIcon); });
            return;
        }
        if (!picking) return;
        if (!dragging && Math.abs(mouse.x - from.x) + Math.abs(mouse.y - from.y) < 6) return;
        dragging = true;
        band.x = Math.min(from.x, mouse.x); band.y = Math.min(from.y, mouse.y);
        band.width = Math.abs(from.x - mouse.x); band.height = Math.abs(from.y - mouse.y);
        app.tab.model.pick(rowsIn(from, Qt.point(mouse.x, mouse.y)));
    }
    onReleased: mouse => {
        if (waiting && mouse.button === Qt.LeftButton) app.tab.model.click(held, false, false);
        dragging = false; picking = false; waiting = false; held = -1;
    }
    onClicked: mouse => {
        const row = rowAt(mouse.x, mouse.y);
        if (app.explorer.options.single_click && mouse.button === Qt.LeftButton && row >= 0 && !(mouse.modifiers & (Qt.ControlModifier | Qt.ShiftModifier))) app.tab.openRow(row);
    }
    onDoubleClicked: mouse => { if (mouse.button === Qt.LeftButton && !app.explorer.options.single_click) app.tab.openRow(rowAt(mouse.x, mouse.y)); }
    onWheel: wheel => {
        const most = Math.max(0, view.contentHeight - view.height);
        view.contentY = Math.max(0, Math.min(most, view.contentY - (wheel.pixelDelta.y || wheel.angleDelta.y / 120 * 66)));
    }
    DropSpot {
        id: drop
        anchors.fill: parent
        property real at: -1
        function rowUnder(x, y) {
            at = y;
            const row = picker.rowAt(x, y);
            // Not a folder that is being dragged itself.
            return row >= 0 && app.explorer.isFolder(app.tab.model.pathAt(row)) ? row : -1;
        }
        targetAt: (x, y) => {
            const row = rowUnder(x, y);
            return row >= 0 ? app.tab.model.pathAt(row) : app.tab.searching ? "" : app.tab.location;
        }
        readonly property int row: over ? (plan, rowUnder(drag.x, drag.y)) : -1
        // Near the top or bottom, the list moves along.
        Timer {
            interval: 30; repeat: true
            running: drop.containsDrag && (drop.at < 24 || drop.at > drop.height - 24)
            onTriggered: picker.view.contentY = Math.max(0, Math.min(Math.max(0, picker.view.contentHeight - picker.view.height), picker.view.contentY + (drop.at < 24 ? -6 : 6)))
        }
    }
    readonly property alias dropRow: drop.row
    Rectangle {
        id: band
        visible: picker.dragging
        color: Qt.alpha(app.look.accent, 0.25)
        border.color: app.look.accent
    }
}

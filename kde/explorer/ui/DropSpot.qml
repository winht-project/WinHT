import QtQuick

// Somewhere files can be dropped. "target" is the folder they go to, and
// "targetAt" works it out from the mouse for lists, where it depends on the row.
DropArea {
    id: spot
    property string target
    property var targetAt: null
    property var plan: ({})
    readonly property bool over: containsDrag && plan.text !== undefined
    keys: ["text/uri-list"]
    function look(drag) {
        const folder = targetAt ? targetAt(drag.x, drag.y) : target;
        plan = app.explorer.dropPlan(Array.from(drag.urls, String), folder, (drag.supportedActions & Qt.MoveAction) !== 0);
        if (plan.text) drag.accept(plan.copy ? Qt.CopyAction : Qt.MoveAction);
        else drag.accepted = false;
        const at = mapToItem(null, drag.x, drag.y);
        app.hint = plan.text ? {text: plan.text, copy: plan.copy, x: at.x, y: at.y} : null;
    }
    onEntered: drag => {
        look(drag);
        // Being refused here would stop it hearing about the next row.
        drag.accepted = true;
    }
    onPositionChanged: drag => look(drag)
    onExited: { plan = {}; app.hint = null; }
    onDropped: drop => {
        look(drop);
        app.hint = null;
        if (!plan.text) return;
        app.explorer.actions.put(plan.paths, targetAt ? targetAt(drop.x, drop.y) : target, plan.copy);
        plan = {};
    }
}

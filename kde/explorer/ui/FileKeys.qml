import QtQuick

// The keyboard in a list of files.
QtObject {
    property Item view
    property int across: 1
    property int page: 10
    function press(event) {
        const files = app.tab.model, shift = event.modifiers & Qt.ShiftModifier;
        const moves = {[Qt.Key_Down]: across, [Qt.Key_Up]: -across, [Qt.Key_Right]: across > 1 ? 1 : 0, [Qt.Key_Left]: across > 1 ? -1 : 0,
                       [Qt.Key_PageDown]: page, [Qt.Key_PageUp]: -page, [Qt.Key_Home]: -files.count, [Qt.Key_End]: files.count};
        if (event.modifiers & (Qt.AltModifier | Qt.MetaModifier)) return;
        if (event.key in moves && files.count) {
            const row = files.focusRow < 0 ? 0 : Math.max(0, Math.min(files.count - 1, files.focusRow + moves[event.key]));
            go(row, shift);
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (files.first) app.tab.open(files.first);
        } else if (event.key === Qt.Key_Backspace) {
            app.tab.back();
        } else if (event.text.trim() && !(event.modifiers & Qt.ControlModifier)) {
            const row = files.findLetter(event.text);
            if (row >= 0) go(row, false);
        } else {
            return;
        }
        event.accepted = true;
    }
    function go(row, shift) {
        app.tab.model.click(row, false, shift);
        view.positionViewAtIndex(row, ListView.Contain);
    }
}

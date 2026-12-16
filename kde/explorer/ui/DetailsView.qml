import QtQuick

// Files in rows, with columns that can be resized and sorted by.
FocusScope {
    id: view
    property var widths: [255, 144, 120, 80]
    readonly property var keys: ["name", "date", "kind", "size"]
    readonly property var titles: ["Name", "Date modified", "Type", "Size"]
    readonly property int total: widths.reduce((sum, each) => sum + each, 0)
    readonly property alias list: list
    function startOf(column) { return widths.slice(0, column).reduce((sum, each) => sum + each, 0); }
    function rowAt(y) { return Math.floor((y + list.contentY) / 22); }

    Item {
        id: header
        x: 15; width: view.total; height: 26
        Repeater {
            model: 4
            Item {
                id: head
                required property int index
                readonly property bool sorted: app.tab.model.sortKey === view.keys[index]
                x: view.startOf(index); width: view.widths[index]; height: 25
                Rectangle { anchors.fill: parent; color: mouse.containsMouse ? app.look.row : "transparent" }
                Words { x: head.index ? 7 : 3; width: parent.width - x - 4; height: parent.height; text: view.titles[head.index]; color: app.look.header }
                Glyph { visible: head.sorted; anchors.horizontalCenter: parent.horizontalCenter; y: -1; side: 9; name: app.tab.model.sortDown ? "chevron-down" : "chevron-up"; colour: app.look.header }
                MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: app.tab.model.sortBy(view.keys[head.index]) }
                Rectangle { x: parent.width - 1; width: 1; height: parent.height; color: app.look.divider }
                MouseArea {
                    x: parent.width - 4; width: 8; height: parent.height
                    cursorShape: Qt.SplitHCursor
                    property real start
                    onPressed: mouse => start = mouse.x
                    onPositionChanged: mouse => {
                        const widths = view.widths.slice();
                        widths[head.index] = Math.max(40, widths[head.index] + mouse.x - start);
                        view.widths = widths;
                    }
                }
            }
        }
    }

    ListView {
        id: list
        y: 31; width: parent.width; height: parent.height - y
        clip: true
        focus: true
        model: app.tab.model
        boundsBehavior: Flickable.StopAtBounds
        interactive: false
        cacheBuffer: 400
        delegate: Item {
            id: row
            required property int index
            required property string name
            required property string path
            required property string date
            required property string kind
            required property string size
            required property string icon
            required property bool selected
            readonly property var cells: [name, date, kind, size]
            width: list.width; height: 22
            FileBox { x: 15; width: view.total - 3; height: 22; index: row.index; selected: row.selected; hovered: picker.over === row.index || picker.dropRow === row.index }
            Picture { x: 20; y: 3; name: row.icon; opacity: app.commands.act.cut.includes(row.path) ? 0.5 : 1 }
            Repeater {
                model: 4
                Words {
                    required property int index
                    x: 15 + view.startOf(index) + (index ? 7 : 24)
                    width: view.widths[index] - (index ? 14 : 28); height: 22
                    horizontalAlignment: index === 3 ? Text.AlignRight : Text.AlignLeft
                    text: row.cells[index]
                    color: index && !row.selected ? app.look.soft : app.look.text
                }
            }
        }
        Picker {
            id: picker
            view: list
            rowAt: (x, y) => x >= 15 && x < 12 + view.total && y >= 0 && view.rowAt(y) < list.count ? view.rowAt(y) : -1
            rowsIn: (a, b) => {
                if (Math.max(a.x, b.x) < 15 || Math.min(a.x, b.x) > 12 + view.total) return [];
                const first = Math.max(0, view.rowAt(Math.min(a.y, b.y))), last = Math.min(list.count - 1, view.rowAt(Math.max(a.y, b.y)));
                return Array.from({length: Math.max(0, last - first + 1)}, (_, i) => first + i);
            }
        }
        RenameBox {
            readonly property int row: path ? app.tab.model.rowOf(path) : -1
            visible: row >= 0
            x: 36; y: row * 22 - list.contentY + 1
            width: Math.max(60, view.widths[0] - 25)
        }
        ScrollLine { target: list }
    }
    FileKeys { id: keys; view: list; across: 1; page: Math.max(1, Math.floor(list.height / 22) - 1) }
    Keys.onPressed: event => keys.press(event)
}

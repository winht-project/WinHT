import QtQuick

// Files as icons or small pictures.
FocusScope {
    id: view
    readonly property int side: ({extra: 256, large: 96, medium: 48})[app.tab.view] ?? 48
    readonly property int box: side === 48 ? 74 : side + 10
    readonly property int tall: side + 50
    readonly property alias list: grid

    GridView {
        id: grid
        x: 15; y: 6
        width: parent.width - 15; height: parent.height - y
        cellWidth: view.box + 2
        cellHeight: view.tall + 2
        clip: true
        focus: true
        model: app.tab.model
        interactive: false
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: 600
        delegate: Item {
            id: cell
            required property int index
            required property string name
            required property string path
            required property string icon
            required property bool picture
            required property bool selected
            width: view.box; height: view.tall
            FileBox {
                width: parent.width; height: Math.min(view.tall, label.y + label.height + 4)
                index: cell.index; selected: cell.selected; hovered: picker.over === cell.index || picker.dropRow === cell.index
            }
            Picture { x: (parent.width - side) / 2; y: 2; side: view.side; name: cell.icon; file: cell.picture && app.explorer.options.thumbnails ? cell.path : ""; opacity: app.commands.act.cut.includes(cell.path) ? 0.5 : 1 }
            Words {
                id: label
                x: 2; y: view.side + 2; width: parent.width - 4
                text: cell.name
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                maximumLineCount: 3
                lineHeight: 15; lineHeightMode: Text.FixedHeight
            }
        }
        Picker {
            id: picker
            view: grid
            rowAt: (x, y) => grid.indexAt(x, y + grid.contentY)
            rowsIn: (a, b) => {
                // Only the icons the box touches, not every one between its corners.
                const columns = Math.max(1, Math.floor(grid.width / grid.cellWidth));
                const cell = p => [Math.min(columns - 1, Math.max(0, Math.floor(p.x / grid.cellWidth))), Math.max(0, Math.floor((p.y + grid.contentY) / grid.cellHeight))];
                const p = cell(Qt.point(Math.min(a.x, b.x), Math.min(a.y, b.y))), q = cell(Qt.point(Math.max(a.x, b.x), Math.max(a.y, b.y)));
                const rows = [];
                for (let down = p[1]; down <= q[1]; down++)
                    for (let along = p[0]; along <= q[0]; along++)
                        if (down * columns + along < grid.count) rows.push(down * columns + along);
                return rows;
            }
        }
        RenameBox {
            readonly property int row: path ? app.tab.model.rowOf(path) : -1
            readonly property int columns: Math.max(1, Math.floor(grid.width / grid.cellWidth))
            visible: row >= 0
            centred: true
            x: (row % columns) * grid.cellWidth; y: Math.floor(row / columns) * grid.cellHeight + view.side + 2 - grid.contentY
            width: view.box
        }
        ScrollLine { target: grid }
    }
    FileKeys { id: keys; view: grid; across: Math.max(1, Math.floor(grid.width / grid.cellWidth)); page: across * Math.max(1, Math.floor(grid.height / grid.cellHeight)) }
    Keys.onPressed: event => keys.press(event)
}

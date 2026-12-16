import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

/**
 * Makes KDE's clock look like Windows 11's: the time and date in the same size, on
 * the right, with the whole year. KDE always draws the date smaller. This works
 * like Tray.qml: it finds the clock in the Start button's panel, hides its text
 * and writes its own in the same place. The order of day and month comes from
 * System Settings > Region & Language, or the clock's own settings.
 */
Item {
    id: root

    property Item clock: null
    property int tries: 0
    property bool on: true

    visible: false
    // Puts KDE's text back if the Start button is removed.
    Component.onDestruction: on = false

    function find(item) {
        if (item.objectName === "digital-clock-compactrepresentation" && "timeFormat" in item) return item;
        for (const child of item.children) {
            const found = find(child);
            if (found) return found;
        }
        return null;
    }

    Timer {
        interval: root.tries < 30 ? 1000 : 30000
        running: !root.clock
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.tries++;
            const panel = root.Window.window?.contentItem;
            root.clock = panel ? root.find(panel) : null;
            if (root.clock) root.tries = 0;
        }
    }

    // KDE's own text: an item with a grid of time and time zone, and the date.
    readonly property Item content: clock ? Array.from(clock.children).find(child => child.children.length === 2 && "columnSpacing" in child.children[0]) ?? null : null
    readonly property Item time: content?.children[0].children[0] ?? null
    readonly property Item zone: content?.children[0].children[1] ?? null
    readonly property Item date: content?.children[1] ?? null
    readonly property Item applet: {
        let item = clock;
        while (item && !("expanded" in item && "compactRepresentationItem" in item)) item = item.parent;
        return item;
    }
    readonly property var settings: clock?.Plasmoid?.configuration ?? null

    // Other layouts, such as with a time zone or in one line, stay as KDE made them.
    readonly property bool fits: on && time !== null && date !== null && zone !== null && !zone.visible
        && !clock.oneLineMode && clock.state === "horizontalPanel" && clock.height >= 40 && time.font.pixelSize < 20

    Binding {
        target: root.content
        when: root.fits
        property: "opacity"
        value: 0
    }
    Binding {
        target: root.content
        when: root.fits
        property: "width"
        // 10px on each side of the text, where the panel adds its own edge.
        value: Math.ceil(lines.implicitWidth) + 20
    }

    Column {
        id: lines
        parent: root.clock ?? root
        visible: root.fits
        opacity: root.clock?.pressed ? 0.78 : 1
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        readonly property bool ownFont: (root.settings?.autoFontAndSize ?? true) || (root.settings?.fontFamily ?? "") === ""
        readonly property string family: (ownFont && ["WinHT Sans", "Selawik"].find(f => Qt.fontFamilies().includes(f))) || (root.time?.font.family ?? "")

        component Line: Text {
            anchors.right: parent.right
            height: 16
            verticalAlignment: Text.AlignVCenter
            textFormat: Text.PlainText
            color: root.time?.Kirigami.Theme.textColor ?? "black"
            font { family: lines.family; weight: root.time?.font.weight ?? Font.Normal; pixelSize: root.time?.font.pixelSize ?? 12 }
            renderType: Text.NativeRendering
        }

        Line { text: root.time?.text ?? "" }
        Line {
            visible: text !== ""
            text: {
                const shown = root.date?.text ?? "";
                if (!shown || (root.settings?.dateFormat ?? "shortDate") !== "shortDate") return shown;
                // KDE's short date has two digits for the year in some regions.
                const format = Qt.locale().dateFormat(Locale.ShortFormat);
                return /y/.test(format) ? Qt.locale().toString(new Date(), format.replace(/y+/, "yyyy")) : shown;
            }
        }
    }

    TrayBox {
        parent: root.clock ?? root
        z: -1
        // KDE draws its own while the calendar is open.
        visible: root.fits && pointer.hovered && !(root.applet?.expanded ?? false)
        anchors.centerIn: parent
        width: parent.width
        height: 40
        pressed: root.clock?.pressed ?? false
        dark: root.clock ? root.clock.Kirigami.Theme.backgroundColor.hslLightness < 0.5 : false
    }
    HoverHandler {
        id: pointer
        parent: root.clock
    }
}

import QtQuick

// The time and the date, in the person's own format but without AM, PM or the year.
Item {
    id: face
    required property string family
    property date now: new Date()
    // Where the top of the digits is, below the top of this item.
    readonly property int digitsTop: Math.round(time.baselineOffset - metrics.tightBoundingRect.height)

    width: Math.max(time.width, day.width)
    height: day.y + day.height

    Timer { interval: 1000; repeat: true; running: face.visible; triggeredOnStart: true; onTriggered: face.now = new Date() }

    TextMetrics { id: metrics; font: time.font; text: "2" }

    Text {
        id: time
        anchors.horizontalCenter: parent.horizontalCenter
        text: {
            const here = Qt.locale();
            return face.now.toLocaleTimeString(here, Locale.ShortFormat).replace(here.amText, "").replace(here.pmText, "").trim();
        }
        color: "#ffffff"
        font { family: face.family; pixelSize: 100; weight: Font.DemiBold }
    }
    Text {
        id: day
        anchors.horizontalCenter: parent.horizontalCenter
        // The date's line is 47px below the time's.
        y: time.baselineOffset + 47 - baselineOffset
        text: face.now.toLocaleDateString(Qt.locale(), Qt.locale().dateFormat(Locale.LongFormat)
            .replace(/^y+\s*(年|'?\.'?)?[\s,]*/, "").replace(/(\s*'(de|del)')?[\s,]*y+('[^']*'|[^\w])*$/, ""))
        color: "#ffffff"
        font { family: face.family; pixelSize: 20; weight: Font.DemiBold }
        renderType: Text.NativeRendering
    }
}

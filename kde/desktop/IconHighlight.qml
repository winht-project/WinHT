// Windows 11's highlight behind a desktop icon: a faint white square on hover
// and a brighter one when selected, with slightly rounded corners. patch.sh
// puts this in place of Plasma's highlight in FolderItemDelegate.qml. Icons in
// folder popups and list views keep Plasma's highlight.
import QtQuick
import org.kde.plasma.extras as PlasmaExtras

Item {
    id: highlight

    property bool hovered: false
    property bool pressed: false // selected
    property bool active: true // the desktop has focus
    property bool onDesktop: true

    Rectangle {
        anchors.fill: parent
        visible: highlight.onDesktop
        radius: 3
        // Measured from Windows 11 over black: hover 35/255, selected 70/255.
        color: Qt.rgba(1, 1, 1, !highlight.pressed ? 0.137
            : highlight.hovered ? 0.33
            : highlight.active ? 0.275 : 0.2)
    }

    PlasmaExtras.Highlight {
        anchors.fill: parent
        visible: !highlight.onDesktop
        hovered: highlight.hovered
        pressed: highlight.pressed
        active: highlight.active
    }
}

// Windows 11's look for a desktop icon while it is dragged: the icon faded, and
// the label with no highlight behind it. The label keeps its shadow when
// Settings > Personalization has label shadows on, as Windows does. patch.sh
// adds one of these to each desktop icon in FolderItemDelegate.qml and grabs it,
// in place of the icon itself, for the picture that follows the pointer. It is
// never seen on the desktop: a grab draws an item even at opacity 0.
import QtQuick
import Qt5Compat.GraphicalEffects
import org.kde.kirigami as Kirigami
import org.kde.plasma.extras as PlasmaExtras

Item {
    id: face

    property Item sourceIcon // the desktop icon's own icon and label
    property Item sourceLabel

    // Measured from Windows 11: the dragged icon at about half strength, and
    // its label a little dimmer than white.
    readonly property real iconOpacity: 0.5
    readonly property real labelOpacity: 0.8

    opacity: 0
    enabled: false

    // Puts the copies where the icon and label are now, and returns the item
    // to grab.
    function prepare() {
        if (sourceIcon) {
            const at = sourceIcon.mapToItem(face, 0, 0);
            ghost.x = at.x;
            ghost.y = at.y;
            ghost.width = sourceIcon.width;
            ghost.height = sourceIcon.height;
        }
        if (sourceLabel) {
            const at = sourceLabel.mapToItem(face, 0, 0);
            text.x = at.x;
            text.y = at.y;
            text.width = sourceLabel.width;
            text.height = sourceLabel.height;
        }
        return face;
    }

    Kirigami.Icon {
        id: ghost
        source: face.sourceIcon ? face.sourceIcon.source : ""
        animated: false
        opacity: face.iconOpacity * (face.sourceIcon ? face.sourceIcon.opacity : 1)
    }

    PlasmaExtras.ShadowedLabel {
        id: text
        visible: face.sourceLabel ? face.sourceLabel.visible : false
        renderShadow: face.sourceLabel ? face.sourceLabel.renderShadow : false
        // The same tight dark shadow as the label on the desktop
        layer.effect: DropShadow {
            verticalOffset: 1
            radius: 2.0
            samples: 5
            spread: 0.5
            color: Qt.rgba(0, 0, 0, 0.9)
        }
        text: face.sourceLabel ? face.sourceLabel.text : ""
        font: face.sourceLabel ? face.sourceLabel.font : Kirigami.Theme.defaultFont
        color: face.sourceLabel ? face.sourceLabel.color : "white"
        wrapMode: face.sourceLabel ? face.sourceLabel.wrapMode : Text.Wrap
        elide: face.sourceLabel ? face.sourceLabel.elide : Text.ElideRight
        maximumLineCount: face.sourceLabel ? face.sourceLabel.maximumLineCount : 2
        horizontalAlignment: face.sourceLabel ? face.sourceLabel.horizontalAlignment : Text.AlignHCenter
        opacity: face.labelOpacity * (face.sourceLabel ? face.sourceLabel.opacity : 1)
    }
}

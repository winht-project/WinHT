import QtQuick
import QtQuick.Controls.Basic

// "Keep these display settings?": a new size or turn goes back by itself after
// 15 seconds unless it's kept, as in Windows.
Popup {
    id: keep
    property var undo: () => {}
    property int left: 15
    function tryOut(apply, revert) {
        apply();
        undo = revert;
        left = 15;
        open();
    }
    function goBack() { close(); undo(); }

    anchors.centerIn: parent
    modal: true
    closePolicy: Popup.NoAutoClose
    width: 420; padding: 0
    background: Rectangle { color: app.look.menu; border.color: app.look.menuEdge; radius: 8 }
    Overlay.modal: Rectangle { color: "#4d000000" }
    Timer { running: keep.opened; interval: 1000; repeat: true; onTriggered: if (--keep.left <= 0) keep.goBack() }
    contentItem: Column {
        Item {
            width: keep.width; height: 120
            Words { x: 24; y: 24; text: "Keep these display settings?"; font.pixelSize: app.look.px(20); font.weight: Font.DemiBold }
            Words { x: 24; y: 68; width: parent.width - 48; text: `Reverting to previous display settings in ${keep.left} seconds.`; wrapMode: Text.WordWrap }
        }
        Rectangle {
            width: keep.width; height: 80
            color: app.look.dark ? "#202020" : "#f3f3f3"
            bottomLeftRadius: 8; bottomRightRadius: 8
            Row {
                x: 24; y: 24; spacing: 8
                WinButton { width: 182; text: "Keep changes"; accent: true; onClicked: keep.close() }
                WinButton { width: 182; text: "Revert"; onClicked: keep.goBack() }
            }
        }
    }
}

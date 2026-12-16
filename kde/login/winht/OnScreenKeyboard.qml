import QtQuick
import QtQuick.VirtualKeyboard

// Qt's on-screen keyboard, for an X11 sign-in screen. It only loads when Qt
// Virtual Keyboard is installed, so the button for it is hidden otherwise.
InputPanel {
    property bool wanted: false
    readonly property bool available: true
    readonly property bool up: visible
    function toggle() {
        wanted = !wanted;
        if (wanted) Qt.inputMethod.show(); else Qt.inputMethod.hide();
    }
    visible: wanted && Qt.inputMethod.visible
}

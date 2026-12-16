import QtQuick
import org.kde.plasma.workspace.keyboardlayout as Keyboards

// The keyboard's language, and the on-screen keyboard.
Item {
    readonly property int layouts: keyboard.layoutsList.length
    readonly property string layout: layouts ? keyboard.layoutsList[keyboard.layout].shortName : ""
    readonly property bool available: Keyboards.KWinVirtualKeyboard.available
    readonly property bool up: Keyboards.KWinVirtualKeyboard.visible
    function next() { keyboard.switchToNextLayout(); }
    function toggle() {
        if (up) Keyboards.KWinVirtualKeyboard.active = false;
        else Keyboards.KWinVirtualKeyboard.forceActivate();
    }
    Keyboards.KeyboardLayout { id: keyboard }
}

import QtQuick
import org.kde.plasma.workspace.keyboardlayout as Keyboards

// KWin's on-screen keyboard, for a Wayland sign-in screen, as on the lock screen.
Item {
    readonly property bool available: Keyboards.KWinVirtualKeyboard.available
    readonly property bool up: Keyboards.KWinVirtualKeyboard.visible
    function toggle() {
        if (up) Keyboards.KWinVirtualKeyboard.active = false;
        else Keyboards.KWinVirtualKeyboard.forceActivate();
    }
}

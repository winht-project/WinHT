import QtQuick
import org.kde.plasma.private.keyboardindicator as KeyboardIndicator

Item {
    readonly property bool on: key.locked
    KeyboardIndicator.KeyState { id: key; key: Qt.Key_CapsLock }
}

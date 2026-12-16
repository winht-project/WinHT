// Made by tools/make-kde-theme.py from WinHT's CSS. Do not edit.
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    // Follows the Plasma style, as the menu's background does.
    property bool dark: Kirigami.Theme.backgroundColor.hslLightness < 0.5
    readonly property int radius: 7
    readonly property color text: dark ? "#ffffffff" : "#e4000000"
    readonly property color textSecondary: dark ? "#c5ffffff" : "#9e000000"
    readonly property color accent: dark ? "#ff4cc2ff" : "#ff0067c0"
    readonly property color accentText: dark ? "#ff000000" : "#ffffffff"
    readonly property color hover: dark ? "#0fffffff" : "#b2ffffff"
    readonly property color pressed: dark ? "#08ffffff" : "#4cf9f9f9"
    readonly property color focusRing: dark ? "#ff969696" : "#ff3e3e3e"
    readonly property color scroll: dark ? "#5dffffff" : "#5c000000"
    readonly property color taskbarHover: dark ? "#0fffffff" : "#80ffffff"
    readonly property color taskbarPressed: dark ? "#0affffff" : "#4cffffff"
    readonly property color taskbarStroke: dark ? "#00000000" : "#0b000000"
    readonly property color taskbarStrokeTop: dark ? "#0dffffff" : "#00000000"
    readonly property color startTint: dark ? "#00000000" : "#17000000"
    readonly property color startBand: dark ? "#2e000000" : "#0a000000"
    readonly property color startLine: dark ? "#15000000" : "#0f000000"
    readonly property color startField: dark ? "#23000000" : "#ffffffff"
    readonly property color startFieldStroke: dark ? "#15ffffff" : "#0f000000"
    readonly property color startHint: dark ? "#87ffffff" : "#9e000000"
    readonly property color card: dark ? "#08ffffff" : "#40ffffff"
    readonly property color cardStroke: dark ? "#29000000" : "#0f000000"
}

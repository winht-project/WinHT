#!/usr/bin/env python3
"""
Shows the current KDE theme's buttons in every state, in the same layout as the
window that tools/windows-reference.ps1 opens on Windows 11. Put screenshots of
the two side by side to compare them. Needs PySide6.

    python3 kde/button-test.py

Standard and Accent are buttons from newer (QtQuick) apps. Classic shows the
buttons of older (QtWidgets) apps, at the size of Windows' classic buttons.
Only the Live row can be clicked: the rest are held in one state.
"""
import platform
import sys

from PySide6.QtCore import QRect, Qt
from PySide6.QtGui import QFontDatabase, QIcon, QPainter, QPixmap
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickImageProvider
from PySide6.QtWidgets import QApplication, QPushButton, QStyle, QStyleOptionButton

QML = '''
import QtQuick
import QtQuick.Controls
import org.kde.union.impl as Union

ApplicationWindow {
    id: window

    readonly property bool dark: palette.window.hslLightness < 0.5
    readonly property int textSize: 14

    title: dark ? "Reference - Dark" : "Reference - Light"
    width: 513; height: 665
    visible: true

    SystemPalette { id: disabledPalette; colorGroup: SystemPalette.Disabled }

    component Words: Text {
        color: window.palette.windowText
        font.family: fontFamily
        font.pixelSize: window.textSize
        lineHeightMode: Text.FixedHeight
        lineHeight: 19
        height: 19
    }

    // A button held in one state, whatever the pointer does.
    component Sample: Button {
        property string look: ""
        text: "Button"
        font.family: fontFamily
        font.pixelSize: window.textSize
        focusPolicy: Qt.NoFocus
        hoverEnabled: false
        enabled: look !== "Disabled"
        down: look === "Pressed"
        Union.Element.states.hovered: look === "Hover" || look === "Pressed"
        Union.Element.states.visualFocus: look === "Focus"
        MouseArea { anchors.fill: parent }
    }

    Item {
        x: 24; y: 24

        Repeater {
            model: ["Standard", "Accent", "Classic"]
            Words { required property string modelData; required property int index; x: 90 + index * 130; text: modelData }
        }
        Repeater {
            model: ["Normal", "Hover", "Pressed", "Disabled", "Focus", "Live"]
            Item {
                required property string modelData
                required property int index
                y: 32 + index * 52; height: 52
                Words { anchors.verticalCenter: parent.verticalCenter; text: modelData }
                Sample { x: 90; anchors.verticalCenter: parent.verticalCenter; look: modelData; visible: modelData !== "Live" }
                Sample { x: 220; anchors.verticalCenter: parent.verticalCenter; look: modelData; highlighted: true; visible: modelData !== "Live" }
                Image { x: 350; visible: modelData !== "Live"; source: visible ? "image://classic/" + index : ""; width: 99; height: 52; sourceSize: Qt.size(99, 52) }
            }
        }
        Button { x: 90; y: 302; text: "Try me"; font.family: fontFamily; font.pixelSize: window.textSize }
        Button { x: 220; y: 302; text: "Try me"; font.family: fontFamily; font.pixelSize: window.textSize; highlighted: true }

        Words { y: 360; text: "Sizes" }
        Row {
            y: 387; spacing: 16
            Sample { text: "OK" }
            Sample { text: "Cancel" }
            Sample { text: "A longer button label" }
        }

        Words { y: 443; text: "Text and surfaces" }
        Row {
            y: 470; spacing: 16
            Words { text: "Primary" }
            Words { text: "Secondary"; color: window.palette.placeholderText }
            Words { text: "Disabled"; color: disabledPalette.windowText }
        }
        // KDE has no layers or cards, so these are Windows' colours.
        Rectangle {
            y: 501; width: 100; height: 48
            color: window.dark ? "#4c3a3a3a" : "#80ffffff"
            Words { anchors.centerIn: parent; text: "Layer" }
        }
        Rectangle {
            x: 116; y: 501; width: 100; height: 48; radius: 4
            color: window.dark ? "#0dffffff" : "#b3ffffff"
            border.color: window.dark ? "#19000000" : "#0f000000"
            Words { anchors.centerIn: parent; text: "Card" }
        }
        Rectangle { y: 573; width: 100; height: 4; color: window.palette.windowText }
        Words {
            y: 585; height: 32; lineHeight: 16; font.pixelSize: 12
            text: "The bar above is 100 pixels wide.\\nScale " + Math.round(Screen.devicePixelRatio * 100) + "%   Accent "
                + ("#FF" + window.palette.highlight.toString().slice(1)).toUpperCase() + "   " + system
        }
    }
}
'''


class ClassicButtons(QQuickImageProvider):
    """Draws a QtWidgets button in the state named by its row number."""

    def __init__(self):
        super().__init__(QQuickImageProvider.ImageType.Pixmap)

    def requestPixmap(self, name, size, requested):
        row = int(name)
        pixmap = QPixmap(requested)
        pixmap.setDevicePixelRatio(requested.width() / 99)
        button = QPushButton('Default' if row == 4 else 'Button')
        font = button.font()
        font.setFamily(QApplication.font().family())
        font.setPixelSize(12)
        button.setFont(font)
        pixmap.fill(button.palette().window().color())
        button.setEnabled(row != 3)

        option = QStyleOptionButton()
        option.initFrom(button)
        option.rect = QRect(0, 0, 75, 23)
        option.text = button.text()
        flag = QStyle.StateFlag
        option.state = flag.State_Active | (flag.State_Enabled if row != 3 else flag.State_None)
        option.state |= flag.State_Sunken if row == 2 else flag.State_Raised
        if row in (1, 2):
            option.state |= flag.State_MouseOver
        if row == 4:
            option.features |= QStyleOptionButton.ButtonFeature.DefaultButton

        painter = QPainter(pixmap)
        painter.setFont(font)
        painter.translate(12, 14)
        button.style().drawControl(QStyle.ControlElement.CE_PushButton, option, painter, button)
        painter.end()
        return pixmap


app = QApplication(sys.argv)
# The same widths as Windows' Segoe UI, if it is installed.
family = next((f for f in ('WinHT Sans', 'Selawik') if f in QFontDatabase.families()), None)
if family:
    font = app.font()
    font.setFamily(family)
    app.setFont(font)
app.setWindowIcon(QIcon.fromTheme('winht-start'))
engine = QQmlApplicationEngine()
engine.addImageProvider('classic', ClassicButtons())
engine.rootContext().setContextProperty('fontFamily', app.font().family())
engine.rootContext().setContextProperty('system', platform.freedesktop_os_release().get('NAME', 'Linux'))
engine.loadData(QML.encode())
sys.exit(app.exec() if engine.rootObjects() else 1)

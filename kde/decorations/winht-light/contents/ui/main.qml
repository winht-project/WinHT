/*
 * WinHT's window frame and title bar for KWin, following css/window.css. The
 * colours and sizes are in Theme.qml, which tools/make-kde-theme.py makes from
 * WinHT's CSS. Edit this folder in tools/kde/decoration, then run that script:
 * it copies it into both themes.
 */
import QtQuick
import org.kde.kwin.decoration

Decoration {
    id: root

    readonly property bool maximized: decoration.client.maximized
    readonly property bool active: decoration.client.active

    // The bottom corners are square: KWin draws the app over them, and only
    // a compiled decoration can have it round the app's own corners.
    readonly property int radius: maximized ? 0 : theme.radius
    readonly property int borderWidth: maximized ? 0 : theme.borderWidth

    Theme {
        id: theme
    }

    // Like Windows' Mica: while the window is in use, the title bar's grey is
    // moved part of the way to the wallpaper's hue, at the same brightness.
    readonly property color mica: {
        const grey = theme.titlebar, w = Wallpaper.average, share = theme.mica;
        const light = 0.3 * w.r + 0.59 * w.g + 0.11 * w.b;
        const mix = (from, to) => Math.max(0, Math.min(1, from + (to - light) * share));
        return Qt.rgba(mix(grey.r, w.r), mix(grey.g, w.g), mix(grey.b, w.b), 1);
    }

    onActiveChanged: if (active) Wallpaper.check()

    Connections {
        target: Wallpaper
        function onReadyChanged() { Wallpaper.offer(root); }
        // The window that was reading the picture closed.
        function onReaderChanged() { Qt.callLater(Wallpaper.offer, root); }
    }

    Loader {
        active: Wallpaper.reader === root
        source: "Average.qml"
    }

    DecorationOptions {
        id: options
        deco: decoration
    }

    Component.onCompleted: {
        borders.left = borders.right = borders.bottom = theme.borderWidth;
        borders.top = theme.borderWidth + theme.titlebarHeight;
        maximizedBorders.top = theme.titlebarHeight;
        extendedBorders.left = extendedBorders.right = extendedBorders.bottom = theme.resizeEdge;
        padding.left = padding.right = theme.shadowLeft;
        padding.top = theme.shadowTop;
        padding.bottom = theme.shadowBottom;
        decoration.installTitleItem(dragArea);
        Wallpaper.check();
        Wallpaper.offer(root);
    }

    // Where the window can be dragged. KWin measures this from the window's
    // corner, not from the shadow's as for everything else here, so it doesn't
    // line up with the title bar on screen. The strip above it resizes the
    // window; KWin can't put that outside the window, as WinHT does.
    Item {
        id: dragArea

        readonly property int resizeStrip: root.maximized ? 0 : 4

        x: root.borderWidth
        y: resizeStrip
        width: root.width - 2 * root.borderWidth - (root.maximized ? 0 : 2 * theme.shadowLeft)
        height: root.borderWidth + theme.titlebarHeight - resizeStrip
    }

    component Shadow: BorderImage {
        anchors.fill: parent
        border {
            left: theme.shadowLeft + theme.shadowInset
            right: theme.shadowLeft + theme.shadowInset
            top: theme.shadowTop + theme.shadowInset
            bottom: theme.shadowBottom + theme.shadowInset
        }
    }

    Shadow {
        source: "shadow-active.png"
        visible: !root.maximized && root.active
    }

    Shadow {
        source: "shadow-inactive.png"
        visible: !root.maximized && !root.active
    }

    Item {
        id: frame

        anchors {
            fill: parent
            leftMargin: root.maximized ? 0 : theme.shadowLeft
            rightMargin: root.maximized ? 0 : theme.shadowLeft
            topMargin: root.maximized ? 0 : theme.shadowTop
            bottomMargin: root.maximized ? 0 : theme.shadowBottom
        }

        // The border is translucent, with nothing of the window behind it.
        Rectangle {
            anchors.fill: parent
            visible: !root.maximized
            color: "transparent"
            border.width: theme.borderWidth
            border.color: theme.border
            topLeftRadius: root.radius
            topRightRadius: root.radius
        }

        Rectangle {
            id: titlebar

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                leftMargin: root.borderWidth
                rightMargin: root.borderWidth
                topMargin: root.borderWidth
            }
            height: theme.titlebarHeight
            color: root.active ? root.mica : theme.titlebar
            topLeftRadius: Math.max(0, root.radius - root.borderWidth)
            topRightRadius: topLeftRadius

            // Click for the window menu, double-click to close, as in Windows.
            MenuButton {
                id: icon
                x: theme.iconLeft
                y: theme.itemTop
                width: 16
                height: 16
            }

            Text {
                anchors {
                    left: icon.right
                    leftMargin: theme.iconGap
                    right: captionButtons.left
                    rightMargin: 8
                }
                // Segoe UI's baseline is 13px down its 16px line. Lining up the
                // baseline, not the box, keeps other fonts level with it.
                y: theme.itemTop + 13 - baselineOffset
                text: decoration.client.caption
                textFormat: Text.PlainText
                elide: Text.ElideRight
                // WinHT Sans is Microsoft's free Selawik, with Segoe UI's widths.
                // Without it, this is the font chosen in System Settings.
                font.family: ["WinHT Sans", "Selawik"].find(f => Qt.fontFamilies().includes(f)) ?? options.titleFont.family
                font.pixelSize: 12
                color: root.active ? theme.title : theme.titleInactive
                renderType: Text.NativeRendering
            }

            Row {
                id: captionButtons
                anchors.right: parent.right

                CaptionButton {
                    enabled: decoration.client.minimizeable
                    onActivated: decoration.requestMinimize()
                    glyph: theme.minimizeGlyph
                }

                CaptionButton {
                    enabled: decoration.client.maximizeable
                    // Right and middle click maximise in one direction only, as elsewhere in KDE.
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onActivated: button => decoration.requestToggleMaximization(button)
                    glyph: root.maximized ? theme.restoreGlyph : theme.maximizeGlyph
                }

                CaptionButton {
                    enabled: decoration.client.closeable
                    onActivated: decoration.requestClose()
                    glyph: theme.closeGlyph
                    hoverColor: theme.closeHover
                    pressedColor: theme.closePressed
                    highlightedGlyphColor: theme.closeGlyphColor
                    // Follows the window's round corner.
                    cornerRadius: titlebar.topRightRadius
                }
            }
        }
    }

    /*
     * Acts only if the mouse is released over it, so that dragging away cancels
     * a press. KWin's own DecorationButton doesn't: KWin reports drags as hover
     * moves, which leave a MouseArea thinking the pointer is still inside.
     */
    component CaptionButton: MouseArea {
        id: captionButton

        signal activated(int button)

        property string glyph
        property color hoverColor: theme.captionHover
        property color pressedColor: theme.captionPressed
        property color highlightedGlyphColor: glyphColor
        property real cornerRadius: 0

        readonly property bool highlighted: enabled && containsMouse && inside
        property bool inside: true
        readonly property color glyphColor: !enabled ? theme.disabled : root.active ? theme.captionGlyph : theme.titleInactive

        width: theme.captionButtonWidth
        height: theme.titlebarHeight
        hoverEnabled: true

        onEntered: inside = true
        onPressed: inside = true
        onPositionChanged: mouse => inside = contains(Qt.point(mouse.x, mouse.y))
        onClicked: mouse => {
            inside = contains(Qt.point(mouse.x, mouse.y));
            if (inside)
                activated(mouse.button);
        }

        Rectangle {
            anchors.fill: parent
            visible: captionButton.highlighted
            color: captionButton.pressed ? captionButton.pressedColor : captionButton.hoverColor
            topRightRadius: captionButton.cornerRadius
        }

        Image {
            // 1px above centre, in line with the icon and text.
            x: (parent.width - 10) / 2
            y: (parent.height - 2 - 10) / 2
            width: 10
            height: 10
            // Drawn at the screen's scale, so the lines stay sharp.
            sourceSize: Qt.size(10 * decoration.client.scale, 10 * decoration.client.scale)
            source: theme.glyphSource(captionButton.glyph,
                                      captionButton.highlighted ? captionButton.highlightedGlyphColor : captionButton.glyphColor)
        }
    }
}

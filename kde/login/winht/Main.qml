import QtQuick
import QtQuick.Effects

/*
 * Windows 11's sign-in screen after the computer starts: a clock, then the
 * person's picture, name and password box after a click or a key, other people
 * at the bottom left, and the network, on-screen keyboard and power at the
 * bottom right, as on WinHT's lock screen.
 *
 * SDDM loads this for every screen and gives it `sddm`, `userModel`,
 * `sessionModel`, `keyboard`, `config` and `primaryScreen`. Every screen can
 * sign in: the sign-in screen comes up where the click or key is, and the others
 * go back to the clock. SDDM sets `primaryScreen` only once, when it makes each
 * screen's window, and screens often come up one by one and change which is the
 * main one, so then no screen, or the wrong one, would have the password box.
 */
Rectangle {
    id: root
    color: "#0b1a33"

    /** Whether the sign-in screen is up, and not the clock. */
    property bool shown: config.clock === "false" || config.clock === false
    /** Between pressing Enter and SDDM's answer. */
    property bool checking: false
    property bool refused: false
    property string message: ""

    property int person: Math.max(0, userModel.lastIndex)
    property int session: Math.max(0, sessionModel.lastIndex)
    // itemAt isn't watched, so the count makes this update once the list is made.
    readonly property var chosen: people.count > person ? people.itemAt(person) : null
    // No list of people: then the name is typed, as for Windows' "Other user".
    readonly property bool other: userModel.count === 0

    FontLoader { source: "fonts/winhtsans-regular.ttf" }
    FontLoader { source: "fonts/winhtsans-semibold.ttf" }
    FontLoader { source: "fonts/winhtsans-bold.ttf" }
    FontLoader { source: "fonts/selawk.ttf" }
    FontLoader { source: "fonts/selawksb.ttf" }
    FontLoader { source: "fonts/selawkb.ttf" }
    readonly property string family: ["WinHT Sans", "Selawik"].find(f => Qt.fontFamilies().includes(f)) ?? Qt.application.font.family

    function show() {
        idle.restart();
        shown = true;
    }

    function hide() {
        if (config.clock === "false" || checking) return;
        shown = false;
        refused = false;
        message = "";
        signIn.clear();
        power.close();
        sessions.close();
    }

    function submit(name, password) {
        if (checking) return;
        checking = true;
        message = "";
        sddm.login(name, password, session);
    }

    // Only the screen in use shows the sign-in screen. A short wait, so that a
    // window that only loses the keyboard for a moment keeps it.
    Connections {
        target: root.Window.window
        function onActiveChanged() {
            if (root.Window.active) leave.stop();
            else leave.restart();
        }
    }
    Timer {
        id: leave
        interval: 300
        onTriggered: if (!root.Window.active) root.hide()
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.checking = false;
            root.refused = true;
            signIn.clear();
            root.show();
        }
        function onInformationMessage(text) {
            root.message = text;
            root.show();
        }
    }

    // Back to the clock when nobody is there.
    Timer {
        id: idle
        interval: 30000
        onTriggered: {
            if (root.checking) restart();
            else root.hide();
        }
    }

    // The picture: sharp behind the clock, blurred behind the sign-in screen.
    Image {
        id: picture
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        source: config.background ? Qt.resolvedUrl(config.background) : ""
        sourceSize: Qt.size(Math.max(1, width), Math.max(1, height))
    }
    Item {
        anchors.fill: parent
        // Software rendering can't blur, so the picture is darker instead.
        visible: opacity > 0 && GraphicsInfo.api !== GraphicsInfo.Software
        opacity: root.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 250 } }
        // A quarter of the size, as it is blurred anyway.
        ShaderEffectSource {
            id: small
            anchors.fill: parent
            visible: false
            sourceItem: picture
            textureSize: Qt.size(Math.max(1, Math.round(width / 4)), Math.max(1, Math.round(height / 4)))
        }
        MultiEffect {
            width: Math.round(parent.width / 4); height: Math.round(parent.height / 4)
            source: small
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 1
            blurMax: 32
            transformOrigin: Item.TopLeft
            scale: 4
            layer.enabled: true
            layer.smooth: true
        }
    }
    // Keeps white text easy to read on any picture.
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: root.shown ? (GraphicsInfo.api === GraphicsInfo.Software ? 0.45 : 0.2) : 0.06
        Behavior on opacity { NumberAnimation { duration: 250 } }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onPressed: {
            // Keys then come to this screen.
            root.Window.window?.requestActivate();
            if (power.visible || sessions.visible) { power.close(); sessions.close(); }
            else root.show();
            signIn.takeFocus();
        }
        onPositionChanged: if (root.shown) idle.restart()
    }

    Clock {
        anchors.horizontalCenter: parent.horizontalCenter
        // As on the lock screen, the digits start just under 19% down.
        y: Math.round(parent.height * 0.1875) - digitsTop - (root.shown ? 60 : 0)
        visible: opacity > 0
        opacity: root.shown ? 0 : 1
        family: root.family
        Behavior on y { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 200 } }
    }

    SignIn {
        id: signIn
        screen: root
        anchors.horizontalCenter: parent.horizontalCenter
        // The middle of the picture, name and box is 41.7% down. The on-screen
        // keyboard takes the bottom of the screen.
        y: Math.max(8, Math.round(parent.height * (onScreen.item?.up ? 0.25 : 0.417) - 153)) + (root.shown ? 0 : 40)
        opacity: root.shown ? 1 : 0
        Behavior on y { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 200 } }
        onUsed: idle.restart()
    }

    // The other people on this computer, at the bottom left.
    Column {
        id: list
        z: 2
        visible: root.shown && userModel.count > 1
        anchors { left: parent.left; leftMargin: 16; bottom: parent.bottom; bottomMargin: 16 }
        spacing: 2
        Repeater {
            id: people
            model: userModel
            Rectangle {
                id: entry
                required property int index
                required property string name
                required property string realName
                required property string icon
                required property bool needsPassword
                readonly property string label: realName || name
                readonly property bool current: index === root.person
                width: Math.min(300, Math.max(220, words.implicitWidth + 80)); height: 64; radius: 4
                color: press.pressed ? "#18ffffff" : current ? "#30ffffff" : press.containsMouse ? "#22ffffff" : "transparent"
                activeFocusOnTab: list.visible
                border { width: activeFocus ? 2 : 0; color: "#ffffff" }
                Accessible.role: Accessible.Button
                Accessible.name: label
                function choose() {
                    root.person = index;
                    root.refused = false;
                    root.message = "";
                    signIn.clear();
                    signIn.takeFocus();
                    idle.restart();
                }
                Keys.onReturnPressed: choose()
                Keys.onEnterPressed: choose()
                Keys.onSpacePressed: choose()
                Avatar { x: 8; anchors.verticalCenter: parent.verticalCenter; width: 48; height: 48; picture: entry.icon }
                Text {
                    id: words
                    x: 68; width: parent.width - x - 8; height: parent.height
                    verticalAlignment: Text.AlignVCenter
                    text: entry.label
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: "#ffffff"
                    font { family: root.family; pixelSize: 14 }
                    renderType: Text.NativeRendering
                }
                MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; onClicked: entry.choose() }
            }
        }
    }

    // The kinds of session, such as Plasma (Wayland) or (X11).
    Repeater {
        id: kinds
        model: sessionModel
        Item { required property string name }
    }

    // The buttons in the corner, 48px apart.
    Row {
        id: corner
        z: 2
        visible: root.shown
        anchors { right: parent.right; rightMargin: 20; bottom: parent.bottom; bottomMargin: 18 }

        CornerButton {
            family: root.family
            readonly property var layouts: keyboard.layouts ?? []
            visible: layouts.length > 1
            text: layouts[keyboard.currentLayout]?.shortName ?? ""
            name: layouts[keyboard.currentLayout]?.longName ?? ""
            onClicked: keyboard.currentLayout = (keyboard.currentLayout + 1) % layouts.length
        }
        CornerButton {
            family: root.family
            visible: kinds.count > 1
            glyph: "desktop"
            name: kinds.itemAt(root.session)?.name ?? "Session"
            chosen: sessions.visible
            onClicked: sessions.visible ? sessions.close() : sessions.open()
        }
        Loader {
            id: network
            visible: status === Loader.Ready
            width: 48; height: 48
            source: "Network.qml"
        }
        CornerButton {
            family: root.family
            visible: root.shown && (onScreen.item?.available ?? false)
            glyph: "person"
            name: "On-screen keyboard"
            onClicked: {
                // What is typed goes to the box in use.
                signIn.takeFocus();
                onScreen.item.toggle();
            }
        }
        CornerButton {
            family: root.family
            visible: power.choices.length > 0
            glyph: "power"
            name: "Power"
            chosen: power.visible
            onClicked: power.visible ? power.close() : power.open()
        }
    }

    Loader {
        id: onScreen
        z: 4
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        source: Qt.platform.pluginName.includes("wayland") ? "OnScreenKeyboardWayland.qml" : "OnScreenKeyboard.qml"
    }

    Menu {
        id: sessions
        z: 3
        family: root.family
        anchors { right: parent.right; rightMargin: 1; bottom: corner.top; bottomMargin: 1 }
        choices: {
            visible; // Read again each time it opens.
            const all = [];
            for (let i = 0; i < kinds.count; i++) {
                const index = i;
                all.push({label: kinds.itemAt(i)?.name ?? "", chosen: index === root.session, run: () => root.session = index});
            }
            return all;
        }
        onClosed: signIn.takeFocus()
    }

    Menu {
        id: power
        objectName: "power"
        z: 3
        family: root.family
        anchors { right: parent.right; rightMargin: 1; bottom: corner.top; bottomMargin: 1 }
        choices: [
            sddm.canSuspend && {label: "Sleep", glyph: "sleep", run: () => sddm.suspend()},
            sddm.canHibernate && {label: "Hibernate", glyph: "sleep", run: () => sddm.hibernate()},
            sddm.canPowerOff && {label: "Shut down", glyph: "power", run: () => sddm.powerOff()},
            sddm.canReboot && {label: "Restart", glyph: "restart", run: () => sddm.reboot()}
        ].filter(choice => choice)
        onClosed: signIn.takeFocus()
    }

    Component.onCompleted: signIn.takeFocus()
}

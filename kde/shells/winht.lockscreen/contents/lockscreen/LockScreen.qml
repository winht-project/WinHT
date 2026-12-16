import QtQuick
import QtCore
import org.kde.kscreenlocker as ScreenLocker

/*
 * Windows 11's lock screen: a clock, then the sign-in screen after a click or a
 * key. kscreenlocker_greet loads this for every screen, and gives it
 * `authenticator`, `config`, `wallpaper` and kscreenlocker_userName and
 * _userImage. If this file can't be loaded, it uses its own plain lock screen.
 *
 * Only what is needed to sign in is in here and SignIn.qml. Everything else is in
 * a Loader, so a missing module never gets in the way of the password.
 */
Item {
    id: root

    // kscreenlocker_greet sets these.
    property bool viewVisible: false
    property bool locked: false

    /** Whether the sign-in screen is up, and not the clock. */
    property bool shown: false
    /** Between a password and its answer. */
    property bool checking: false
    property bool refused: false
    /** Signed in without a password, so a button has to be pressed. */
    property bool open: false
    property string message: ""
    // How the chosen way to sign in works.
    property bool takesPassword: true
    property bool expectsPrompt: true
    property bool showsPrompt: false

    readonly property string family: ["WinHT Sans", "Selawik"].find(f => Qt.fontFamilies().includes(f)) ?? Application.font.family
    readonly property bool waiting: authenticator.inPasswordDelay === true
    property string pending: ""

    implicitWidth: 800
    implicitHeight: 600

    function show() {
        idle.restart();
        shown = true;
    }

    function hide() {
        shown = false;
        refused = false;
        message = "";
        Typed.password = "";
        menu.close();
        signIn.takeFocus();
    }

    function submit() {
        if (checking || open) return;
        const password = Typed.password;
        checking = true;
        message = "";
        // After a wrong password there is a short wait before the next try.
        if (waiting) pending = password;
        else authenticator.respond(password);
    }

    function say(text) {
        if (!text) return;
        if (!message.includes(text)) message = message ? message + "\n" + text : text;
        show();
    }

    onWaitingChanged: {
        if (waiting || !checking || !pending) return;
        authenticator.respond(pending);
        pending = "";
    }

    onShownChanged: {
        if (shown) Window.window?.requestActivate();
        authenticator.startAuthenticating();
    }

    Connections {
        target: authenticator

        function onFailed(kind) {
            // Others, such as a fingerprint, have their own messages.
            if (kind != 0) return;
            root.checking = false;
            root.pending = "";
            Typed.password = "";
            root.refused = true;
            root.show();
            authenticator.startAuthenticating();
        }

        function onSucceeded() {
            // Stops the other ways to sign in, which would time out.
            authenticator.stopAuthenticating();
            if (!root.expectsPrompt || authenticator.hadPrompt) {
                Qt.quit();
                return;
            }
            root.checking = false;
            root.open = true;
            root.show();
        }

        function onInfoMessageChanged() { root.say(authenticator.infoMessage); }
        function onErrorMessageChanged() { root.say(authenticator.errorMessage); }
        function onPromptChanged() { root.say(authenticator.prompt); }
        function onPromptForSecretChanged() {
            signIn.takeFocus();
            if (root.showsPrompt) root.say(authenticator.promptForSecret);
        }
    }

    // Keeps the password check running while it can be used.
    Timer {
        interval: 1000
        repeat: true
        running: root.shown && !authenticator.unlocked
        onTriggered: authenticator.startAuthenticating()
    }

    // Back to the clock when nobody is there.
    Timer {
        id: idle
        interval: 30000
        onTriggered: {
            if (root.checking || root.open) restart();
            else root.hide();
        }
    }

    ScreenLocker.ActiveScreenMonitor {
        lockscreenState: ScreenLocker.LockscreenState
        window: root.Window.window
        onActiveChanged: if (!active && root.shown) root.hide()
    }

    Backdrop {
        id: backdrop
        anchors.fill: parent
        blurred: root.shown
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onPressed: {
            if (menu.visible) menu.close();
            else root.show();
            signIn.takeFocus();
        }
        onPositionChanged: if (root.shown) idle.restart()
    }

    ClockFace {
        anchors.horizontalCenter: parent.horizontalCenter
        // In the pictures, the digits start just under 19% down.
        y: Math.round(parent.height * 0.1875) - digitsTop - (root.shown ? 60 : 0)
        visible: opacity > 0
        opacity: root.shown || (config?.alwaysShowClock ?? true) === false || (config?.hideClockWhenIdle ?? false) ? 0 : 1
        family: root.family
        Behavior on y { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 200 } }
    }

    SignIn {
        id: signIn
        lock: root
        anchors.horizontalCenter: parent.horizontalCenter
        // The middle of the picture, name and box is 41.7% down. The on-screen
        // keyboard takes the bottom of the screen.
        y: Math.max(8, Math.round(parent.height * (keyboard.item?.up ? 0.25 : 0.417) - 153)) + (root.shown ? 0 : 40)
        opacity: root.shown ? 1 : 0
        Behavior on y { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 200 } }
        onUsed: idle.restart()
    }

    Loader {
        active: config?.showMediaControls ?? true
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 90 }
        width: 320
        opacity: root.shown ? 0 : 1
        visible: opacity > 0
        source: root.fromPlasma("MediaControls.qml")
    }

    // The volume and brightness that Plasma shows.
    Loader {
        active: root.viewVisible
        z: 3
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 18 }
        source: root.fromPlasma("LockOsd.qml")
    }

    function fromPlasma(file) {
        return StandardPaths.locate(StandardPaths.GenericDataLocation, "plasma/shells/org.kde.plasma.desktop/contents/lockscreen/" + file);
    }

    Loader {
        id: sessions
        source: "Sessions.qml"
        onLoaded: item.aboutToSleep.connect(root.hide)
    }

    Loader {
        id: keyboard
        source: "Keyboard.qml"
    }

    // The buttons in the corner, 48px apart.
    Row {
        id: corner
        z: 2
        anchors { right: parent.right; rightMargin: 20; bottom: parent.bottom; bottomMargin: 18 }

        CornerButton {
            lock: root
            visible: root.shown && (keyboard.item?.layouts ?? 0) > 1
            text: keyboard.item?.layout ?? ""
            name: text
            onClicked: keyboard.item.next()
        }
        Loader {
            visible: active && (item?.visible ?? false)
            width: 48; height: 48
            source: "Power.qml"
        }
        Loader {
            width: 48; height: 48
            source: "Network.qml"
        }
        CornerButton {
            lock: root
            visible: root.shown && (keyboard.item?.available ?? false)
            glyph: "person"
            name: i18ndc("plasma_shell_org.kde.plasma.desktop", "Button to show/hide virtual keyboard", "Virtual Keyboard")
            onClicked: {
                // What is typed goes to the item in use.
                signIn.takeFocus();
                keyboard.item.toggle();
            }
        }
        CornerButton {
            id: power
            lock: root
            visible: root.shown && menu.choices.length > 0
            glyph: "power"
            name: "Power"
            chosen: menu.visible
            onClicked: menu.visible ? menu.close() : menu.open()
        }
    }

    CornerMenu {
        id: menu
        z: 2
        lock: root
        anchors { right: parent.right; rightMargin: 1; bottom: corner.top; bottomMargin: 1 }
        choices: sessions.item?.choices ?? []
        onClosed: signIn.takeFocus()
    }

    Component.onCompleted: signIn.takeFocus()
}

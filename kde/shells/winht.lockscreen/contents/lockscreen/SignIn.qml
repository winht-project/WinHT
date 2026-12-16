import QtQuick
import org.kde.kscreenlocker as ScreenLocker

// The person's picture and name, and the password box.
Item {
    id: signIn

    required property var lock
    signal used()

    width: 400
    height: 306

    function takeFocus() { input.forceActiveFocus(); }

    Rectangle {
        id: circle
        anchors.horizontalCenter: parent.horizontalCenter
        width: 192; height: 192; radius: 96
        color: "#10ffffff"
        Glyph {
            anchors.fill: parent
            visible: photo.status !== Image.Ready
            side: 192
            name: "user"
        }
        Loader {
            id: photo
            readonly property int status: item?.status ?? Image.Null
            anchors.fill: parent
            active: !!kscreenlocker_userImage
            source: "Photo.qml"
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 205
        width: 560
        horizontalAlignment: Text.AlignHCenter
        text: kscreenlocker_userName
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: "#ffffff"
        font { family: signIn.lock.family; pixelSize: 28; weight: Font.DemiBold }
        renderType: Text.NativeRendering
    }

    Item {
        id: box
        anchors.horizontalCenter: parent.horizontalCenter
        y: 270; width: 294; height: 36
        // It stays there when it can't be seen, to catch the first key.
        opacity: signIn.lock.takesPassword && !signIn.lock.refused && !signIn.lock.open ? 1 : 0

        Rectangle { anchors.fill: parent; radius: 5; color: "transparent"; border.color: "#16ffffff" }
        // Clear until it's used or pointed at. The line below is blue while typing.
        readonly property bool dark: signIn.lock.shown && (input.activeFocus || over.hovered)
        HoverHandler { id: over }
        Item {
            x: 1; y: box.dark ? 2 : 34
            width: 292; height: 36 - y
            clip: true
            Rectangle { y: 2 - parent.y; width: 292; height: 34; radius: 4; color: input.activeFocus ? "#0078d4" : "#8bffffff" }
        }
        Rectangle { x: 1; y: 1; width: 292; height: 33; radius: 4; color: box.dark ? "#1e2440" : "transparent" }

        Text {
            x: 9; height: 34
            verticalAlignment: Text.AlignVCenter
            visible: !input.text
            text: i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:placeholder in text field", "Password")
            color: "#c7c8d0"
            font { family: signIn.lock.family; pixelSize: 14 }
            renderType: Text.NativeRendering
        }
        TextInput {
            id: input
            x: 9; width: (eye.visible ? eye.x : arrow.x) - x - 4; height: 34
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            focus: true
            activeFocusOnTab: true
            color: "#ffffff"
            selectionColor: "#0078d4"
            font { family: signIn.lock.family; pixelSize: 14 }
            renderType: TextInput.NativeRendering
            echoMode: eye.held ? TextInput.Normal : TextInput.Password
            passwordCharacter: "●"
            inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
            readOnly: signIn.lock.checking
            opacity: signIn.lock.checking ? 0.6 : 1
            cursorVisible: signIn.lock.shown && activeFocus
            selectByMouse: true
            Accessible.name: i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:placeholder in text field", "Password")

            onTextEdited: Typed.password = text

            Keys.onPressed: event => {
                const lock = signIn.lock;
                const enter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;
                // The first key shows the sign-in screen. A letter also goes in the box.
                const letter = event.text.length > 0 && event.text >= " " && event.key !== Qt.Key_Space && event.key !== Qt.Key_Delete;
                signIn.used();
                if (event.key === Qt.Key_Escape) {
                    // This also turns the screen off.
                    lock.hide();
                    event.accepted = true;
                } else if (!lock.shown) {
                    lock.show();
                    event.accepted = !letter;
                } else if (lock.open) {
                    if (enter || event.key === Qt.Key_Space) Qt.quit();
                    event.accepted = event.key !== Qt.Key_Tab && event.key !== Qt.Key_Backtab;
                } else if (lock.refused) {
                    lock.refused = false;
                    event.accepted = !letter;
                } else if (enter) {
                    if (lock.takesPassword) lock.submit();
                    event.accepted = true;
                }
            }

            Connections {
                target: Typed
                function onPasswordChanged() { if (input.text !== Typed.password) input.text = Typed.password; }
            }
        }
        BoxButton {
            id: eye
            lock: signIn.lock
            x: 222; visible: input.text.length > 0 && !signIn.lock.checking
            glyph: "eye"
            name: "Show password"
            onHeldChanged: signIn.takeFocus()
        }
        BoxButton {
            id: arrow
            lock: signIn.lock
            x: 259
            glyph: "arrow"
            name: i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button accessible only", "Unlock")
            onClicked: { signIn.takeFocus(); signIn.lock.submit(); }
        }
    }

    // In place of the box after a wrong password, or when none is needed.
    Text {
        id: refusal
        anchors.horizontalCenter: parent.horizontalCenter
        y: 262; width: 400
        visible: signIn.lock.refused
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: "The password is incorrect. Try again."
        color: "#ffffff"
        font { family: signIn.lock.family; pixelSize: 14 }
        renderType: Text.NativeRendering
    }
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: signIn.lock.refused ? 296 : 270
        visible: signIn.lock.refused || signIn.lock.open
        width: 120; height: 32; radius: 4
        color: press.pressed ? "#2affffff" : press.containsMouse ? "#3cffffff" : "#33ffffff"
        border.color: "#22ffffff"
        Accessible.role: Accessible.Button
        Accessible.name: label.text
        Text {
            id: label
            anchors.centerIn: parent
            text: signIn.lock.open ? i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button no-password unlock", "Unlock") : "OK"
            color: "#ffffff"
            font { family: signIn.lock.family; pixelSize: 14 }
            renderType: Text.NativeRendering
        }
        MouseArea {
            id: press
            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
                if (signIn.lock.open) Qt.quit();
                signIn.lock.refused = false;
                signIn.takeFocus();
            }
        }
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: signIn.lock.refused ? 344 : 318
        spacing: 8

        Loader {
            id: caps
            source: "CapsLock.qml"
            visible: false
        }
        Repeater {
            model: [
                (caps.item?.on ?? false) ? i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:status", "Caps Lock is on") : "",
                signIn.lock.message,
                (authenticator.authenticatorTypes & ScreenLocker.Authenticator.Fingerprint) ? i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:usagetip", "(or scan your fingerprint on the reader)") : "",
                (authenticator.authenticatorTypes & ScreenLocker.Authenticator.Smartcard) ? i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:usagetip", "(or scan your smartcard)") : ""
            ]
            Text {
                required property string modelData
                anchors.horizontalCenter: parent.horizontalCenter
                width: 400
                visible: text !== ""
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: modelData
                textFormat: Text.PlainText
                color: "#ffffff"
                font { family: signIn.lock.family; pixelSize: 14 }
                renderType: Text.NativeRendering
            }
        }

        // Other ways to sign in, if the computer is set up for more than one.
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: ways.count > 1
            spacing: 4
            Repeater {
                id: ways
                model: ScreenLocker.AuthenticatorModel
                CornerButton {
                    required property int type
                    required property string iconName
                    required property string tooltip
                    required property bool passwordField
                    required property bool expectingPrompt
                    required property bool showPrompt
                    required property bool functional
                    lock: signIn.lock
                    icon: iconName
                    name: tooltip
                    enabled: functional
                    chosen: authenticator.authenticator === type
                    function choose() {
                        authenticator.authenticator = type;
                        signIn.lock.message = "";
                        signIn.lock.takesPassword = passwordField;
                        signIn.lock.expectsPrompt = expectingPrompt;
                        signIn.lock.showsPrompt = showPrompt;
                        signIn.takeFocus();
                    }
                    onClicked: choose()
                    onFunctionalChanged: {
                        if (functional) return;
                        signIn.lock.message = "";
                        if (chosen) signIn.lock.takesPassword = false;
                        signIn.lock.say(i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:status", "This authentication method is not functioning correctly. Please try another method, and check your system configuration."));
                    }
                    Component.onCompleted: if (chosen) choose()
                }
            }
        }
    }
}

import QtQuick

// The person's picture and name, and the password box.
Item {
    id: signIn

    required property var screen
    signal used()

    readonly property var person: screen.chosen
    readonly property bool needsPassword: screen.other || (person?.needsPassword ?? true)

    width: 400
    height: 306

    function takeFocus() {
        if (screen.other && !typedName.text) typedName.forceActiveFocus();
        else input.forceActiveFocus();
    }
    function clear() { input.text = ""; }
    function submit() {
        const name = screen.other ? typedName.text : (person?.name ?? "");
        if (!name) { typedName.forceActiveFocus(); return; }
        screen.submit(name, input.text);
    }

    // What every key does first: the first shows the sign-in screen, and Escape
    // goes back to the clock. Returns whether the key is used up.
    function key(event) {
        const enter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;
        // A letter also goes in the box.
        const letter = event.text.length > 0 && event.text >= " " && event.key !== Qt.Key_Space && event.key !== Qt.Key_Delete;
        used();
        if (event.key === Qt.Key_Escape) {
            screen.hide();
            return true;
        }
        if (!screen.shown) {
            screen.show();
            return !letter;
        }
        if (screen.refused) {
            screen.refused = false;
            return !letter;
        }
        if (enter) {
            if (screen.checking) return true;
            submit();
            return true;
        }
        return false;
    }

    Avatar {
        id: circle
        anchors.horizontalCenter: parent.horizontalCenter
        width: 192; height: 192
        picture: signIn.screen.other ? "" : (signIn.person?.icon ?? "")
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 205
        width: 560
        horizontalAlignment: Text.AlignHCenter
        text: signIn.screen.other ? "Other user" : (signIn.person?.label ?? "")
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: "#ffffff"
        font { family: signIn.screen.family; pixelSize: 28; weight: Font.DemiBold }
        renderType: Text.NativeRendering
    }

    // The boxes, which stay there when they can't be seen, to catch the first key.
    Column {
        id: boxes
        anchors.horizontalCenter: parent.horizontalCenter
        y: signIn.screen.other ? 226 : 270
        spacing: 8
        opacity: !signIn.screen.refused && !signIn.screen.checking ? 1 : 0

        Field {
            id: nameBox
            visible: signIn.screen.other
            screen: signIn.screen
            input: typedName
            hint: "User name"
            TextInput {
                id: typedName
                x: 9; width: 292 - 18; height: 34
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                activeFocusOnTab: visible
                color: "#ffffff"
                selectionColor: "#0078d4"
                font { family: signIn.screen.family; pixelSize: 14 }
                renderType: TextInput.NativeRendering
                cursorVisible: signIn.screen.shown && activeFocus
                selectByMouse: true
                inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                Accessible.name: "User name"
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        signIn.used();
                        input.forceActiveFocus();
                        event.accepted = true;
                    } else event.accepted = signIn.key(event);
                }
            }
        }

        Field {
            id: box
            screen: signIn.screen
            input: input
            hint: "Password"
            // Without a password there is only the button to sign in.
            opacity: signIn.needsPassword ? 1 : 0

            TextInput {
                id: input
                x: 9; width: (eye.visible ? eye.x : arrow.x) - x - 4; height: 34
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                focus: true
                activeFocusOnTab: true
                color: "#ffffff"
                selectionColor: "#0078d4"
                font { family: signIn.screen.family; pixelSize: 14 }
                renderType: TextInput.NativeRendering
                echoMode: eye.held ? TextInput.Normal : TextInput.Password
                passwordCharacter: "●"
                inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                readOnly: signIn.screen.checking
                cursorVisible: signIn.screen.shown && activeFocus
                selectByMouse: true
                Accessible.name: "Password"
                Keys.onPressed: event => event.accepted = signIn.key(event)
            }
            BoxButton {
                id: eye
                x: 222; visible: input.text.length > 0
                glyph: "eye"
                name: "Show password"
                onHeldChanged: input.forceActiveFocus()
            }
            BoxButton {
                id: arrow
                x: 259
                glyph: "arrow"
                name: "Sign in"
                onClicked: { input.forceActiveFocus(); signIn.submit(); }
            }
        }
    }

    // While signing in.
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 262
        spacing: 14
        visible: signIn.screen.checking
        Dots { anchors.horizontalCenter: parent.horizontalCenter; visible: parent.visible }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Welcome"
            color: "#ffffff"
            font { family: signIn.screen.family; pixelSize: 20 }
            renderType: Text.NativeRendering
        }
    }

    // After a wrong password, or as the button when none is needed.
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 262; width: 400
        visible: signIn.screen.refused
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: "The password is incorrect. Try again."
        color: "#ffffff"
        font { family: signIn.screen.family; pixelSize: 14 }
        renderType: Text.NativeRendering
    }
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: signIn.screen.refused ? 296 : 270
        visible: !signIn.screen.checking && (signIn.screen.refused || !signIn.needsPassword)
        width: 120; height: 32; radius: 4
        color: press.pressed ? "#2affffff" : press.containsMouse ? "#3cffffff" : "#33ffffff"
        border.color: "#22ffffff"
        Accessible.role: Accessible.Button
        Accessible.name: label.text
        Text {
            id: label
            anchors.centerIn: parent
            text: signIn.screen.refused ? "OK" : "Sign in"
            color: "#ffffff"
            font { family: signIn.screen.family; pixelSize: 14 }
            renderType: Text.NativeRendering
        }
        MouseArea {
            id: press
            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
                if (signIn.screen.refused) signIn.screen.refused = false;
                else signIn.submit();
                signIn.takeFocus();
            }
        }
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: signIn.screen.refused ? 344 : 318
        spacing: 8
        visible: !signIn.screen.checking
        Repeater {
            model: [
                keyboard.capsLock ? "Caps Lock is on" : "",
                signIn.screen.message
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
                font { family: signIn.screen.family; pixelSize: 14 }
                renderType: Text.NativeRendering
            }
        }
    }
}

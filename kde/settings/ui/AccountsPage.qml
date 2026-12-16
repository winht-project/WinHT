import QtQuick

// Accounts: who is signed in. Changing the picture and password stays with KDE's page,
// which asks for the password the right way.
Page {
    readonly property var info: app.settings.account.info

    Item {
        width: parent.width; height: 132
        Rectangle {
            y: 12; width: 96; height: 96; radius: 48
            color: app.look.dark ? "#3a3a3a" : "#d6d6d6"
            clip: true
            Image {
                visible: !!app.settings.userPicture
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(192, 192)
                source: app.settings.userPicture ? "file://" + app.settings.userPicture : ""
            }
        }
        Words { x: 120; y: 26; height: 28; text: info.name ?? ""; font.pixelSize: app.look.px(20); font.weight: Font.DemiBold }
        Words { x: 120; y: 56; height: 20; text: "Local account"; color: app.look.soft }
        Words { x: 120; y: 76; height: 20; text: info.admin ? "Administrator" : "Standard user"; color: app.look.soft }
    }
    Words { height: 40; text: "Account settings"; font.weight: Font.DemiBold }
    Card { glyph: "picture"; title: "Your info"; detail: "Your picture, name and email"; kind: "out"; onClicked: app.settings.openKde("kcm_users") }
    Card { glyph: "power"; title: "Sign-in options"; detail: "Password, fingerprint, automatic sign-in"; kind: "out"; onClicked: app.settings.openKde("kcm_users") }
    Card { glyph: "about"; title: "Other users"; detail: "Add people who use this computer"; kind: "out"; onClicked: app.settings.openKde("kcm_users") }
}

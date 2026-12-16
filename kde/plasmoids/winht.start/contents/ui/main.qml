/*
 * WinHT's Start button and Start menu for KDE. The colours are in Colours.qml,
 * which tools/make-kde-theme.py makes from WinHT's CSS. Edit the other files
 * in tools/kde/start, then run that script.
 */
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.private.kicker as Kicker
import org.kde.plasma.workspace.dbus as DBus
import "TaskButtons.js" as TaskButtons

PlasmoidItem {
    id: root

    readonly property Kicker.RootModel apps: Kicker.RootModel {
        autoPopulate: false
        appletInterface: root
        flat: true
        sorted: true
        showSeparators: false
        showTopLevelItems: false
        showAllApps: true
        showAllAppsCategorized: false
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        showFavoritesPlaceholder: false

        Component.onCompleted: {
            const config = Plasmoid.configuration;
            favoritesModel.initForClient(config.favoritesClient || "winht.start.favorites.instance-" + Plasmoid.id);
            if (!config.pinsReady) {
                if (!config.favoritesClient && favoritesModel.count < 1)
                    favoritesModel.portOldFavorites(config.firstPins);
                config.pinsReady = true;
            }
        }
    }

    readonly property Kicker.RunnerModel results: Kicker.RunnerModel {
        appletInterface: root
        mergeResults: true
        favoritesModel: root.apps.favoritesModel
    }

    readonly property Kicker.RecentUsageModel recent: Kicker.RecentUsageModel {
        favoritesModel: root.apps.favoritesModel
    }

    readonly property Kicker.SystemModel system: Kicker.SystemModel {
        favoritesModel: root.apps.systemFavoritesModel
    }

    // Whether the taskbar's window buttons have text.
    property bool labels: true

    function setLabels(wanted) {
        const code = TaskButtons.code + `
            panels().forEach(function (panel) {
                if (panel.widgets("winht.start").length) taskButtons(panel, ${!wanted});
            });`;
        DBus.SessionBus.asyncCall({
            service: "org.kde.plasmashell",
            path: "/PlasmaShell",
            iface: "org.kde.PlasmaShell",
            member: "evaluateScript",
            arguments: [new DBus.string(code)],
            signature: "(s)"
        });
    }

    Plasmoid.icon: "winht-start"
    preferredRepresentation: compactRepresentation
    // Opens straight away, as Windows' does, instead of on the first click.
    activationTogglesExpanded: true
    toolTipMainText: i18n("Start")
    toolTipSubText: ""

    compactRepresentation: MouseArea {
        property bool wasExpanded

        // Square, as Windows' highlight is. The panel adds the space around it.
        Layout.minimumWidth: height
        Layout.maximumWidth: Layout.minimumWidth
        hoverEnabled: true
        Accessible.name: i18n("Start")
        Accessible.role: Accessible.Button
        onPressed: wasExpanded = root.expanded
        onClicked: root.expanded = !wasExpanded

        Tray {}
        ClockLook {}

        TaskIcons {
            onFound: iconsOnly => root.labels = !iconsOnly
        }

        // A 40px square on a 48px taskbar. KDE draws its own while the menu is open.
        TrayBox {
            anchors.centerIn: parent
            width: parent.height
            height: width
            dark: parent.Kirigami.Theme.backgroundColor.hslLightness < 0.5
            pressed: parent.pressed
            opacity: parent.containsMouse && !root.expanded ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 80 } }
        }

        Kirigami.Icon {
            anchors.centerIn: parent
            width: 32
            height: 32
            source: Plasmoid.icon
            // Like Windows 11, a lighter accent on a dark taskbar and a deeper one on
            // a light taskbar, so the kestrel stands out whatever the accent is.
            readonly property bool dark: parent.Kirigami.Theme.backgroundColor.hslLightness < 0.5
            isMask: true
            color: Qt.tint(Kirigami.Theme.highlightColor, dark ? Qt.rgba(1, 1, 1, 0.45) : Qt.rgba(0, 0, 0, 0.2))
            // Windows' icon shrinks while it is pressed.
            scale: parent.pressed ? 0.85 : 1
            Behavior on scale { NumberAnimation { duration: 80 } }
        }
    }

    fullRepresentation: StartMenu {
        applet: root
    }

    Kicker.ProcessRunner {
        id: processRunner
    }

    // Windows 11's right-click menu for the taskbar, with the Start button's
    // own entries on top when the right-click is on it.
    TaskbarMenu {
        applet: root
        startActions: [
            {label: i18n("Show labels on the taskbar"), glyph: "labels", mark: root.labels ? "check" : "", run: () => root.setLabels(!root.labels)},
            {label: i18n("Edit applications"), glyph: "edit", run: () => processRunner.runMenuEditor()}
        ]
    }

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Show Labels on the Taskbar")
            checkable: true
            checked: root.labels
            onTriggered: root.setLabels(!root.labels)
        },
        PlasmaCore.Action {
            text: i18n("Edit Applications…")
            icon.name: "kmenuedit"
            onTriggered: processRunner.runMenuEditor()
        }
    ]
}

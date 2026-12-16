import QtQuick
import org.kde.plasma.private.battery
import org.kde.plasma.workspace.components as Workspace

// The battery, on computers that have one.
Item {
    visible: battery.hasInternalBatteries
    BatteryControlModel { id: battery }
    Workspace.BatteryIcon {
        anchors.centerIn: parent
        width: 22; height: 22
        pluggedIn: battery.pluggedIn
        hasBattery: battery.hasCumulative
        percent: battery.percent
    }
}

import QtQuick
import org.kde.plasma.networkmanagement as PlasmaNM

// Shows how the computer is connected.
Item {
    PlasmaNM.ConnectionIcon { id: connection }
    Glyph {
        anchors.centerIn: parent
        name: {
            const icon = connection.connectionIcon;
            if (icon.startsWith("network-wired") && !icon.includes("unavailable") && !icon.includes("disconnected")) return "wired";
            if (/^network-(wireless|mobile)/.test(icon) && !icon.includes("disconnected") && !icon.includes("available")) return "wifi";
            return "offline";
        }
    }
}

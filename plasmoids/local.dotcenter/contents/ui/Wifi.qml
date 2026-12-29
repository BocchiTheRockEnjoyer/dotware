import QtQuick
import org.kde.plasma.networkmanagement as PlasmaNM
Item {
    readonly property bool available: devices.wirelessDeviceAvailable && net.wirelessHwEnabled      // (true without any Wi-Fi hardware too)
    readonly property bool active: net.wirelessEnabled && net.networkingEnabled
    function toggle() { handler.enableWireless(!net.wirelessEnabled) }
    PlasmaNM.EnabledConnections { id: net }
    PlasmaNM.AvailableDevices { id: devices }
    PlasmaNM.Handler { id: handler }
}

pragma Singleton
import Quickshell
import Quickshell.Bluetooth
import QtQuick

Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool powered: adapter?.enabled ?? false
    readonly property list<var> devices: Bluetooth.devices?.values ?? []
    readonly property list<var> paired: devices.filter(d => d.paired || d.trusted)
    readonly property int connectedCount: devices.filter(d => d.connected).length

    function togglePower(): void {
        if (adapter)
            adapter.enabled = !adapter.enabled;
    }

    function toggleDevice(device): void {
        if (!device)
            return;
        if (device.connected)
            device.disconnect();
        else
            device.connect();
    }
}

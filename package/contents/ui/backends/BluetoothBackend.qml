import QtQuick
import org.kde.kcmutils as KCMUtils
import org.kde.bluezqt as BluezQt
import org.kde.plasma.private.bluetooth as PlasmaBt

// Bluetooth backend (BlueZ via BluezQt, shared state with the Plasma applet).
// Shared with KdeControlPanelTahoe.
//
// Interface:
//   available, enabled, connectedDevice (summary string)
//   devices — model of known devices, roles: Name, Ubi, Icon, Paired, Connected,
//             Connecting, Disconnecting, ConnectionFailed, Battery …
//   toggle(), toggleDevice(ubi), pairNewDevice(), openSettings()
QtObject {
    id: backend

    readonly property var manager: BluezQt.Manager

    readonly property bool available: manager.operational && manager.adapters.length > 0
    readonly property bool enabled: manager.bluetoothOperational
    readonly property var connectedDevices: manager.connectedDevices
    readonly property string connectedDevice: connectedDevices.length === 0 ? ""
        : connectedDevices.length === 1 ? connectedDevices[0].name
        : i18np("%1 device", "%1 devices", connectedDevices.length)

    // The singleton keeps connecting/disconnecting state in sync with the system applet.
    readonly property var stateModel: PlasmaBt.SharedDevicesStateProxyModel

    // All known devices; pages filter on the Paired/Connected roles.
    readonly property var devices: stateModel

    // Same sequence as the Plasma Bluetooth applet: rfkill first, then adapters.
    function toggle() {
        const enable = !enabled;
        manager.bluetoothBlocked = !enable;
        for (const adapter of manager.adapters) {
            adapter.powered = enable;
        }
    }

    function toggleDevice(ubi) {
        const device = manager.deviceForUbi(ubi);
        if (!device) {
            return;
        }
        if (device.connected) {
            stateModel.registerDisconnectingCallForDeviceUbi(device.disconnectFromDevice(), ubi);
        } else {
            stateModel.registerConnectingCallForDeviceUbi(device.connectToDevice(), ubi);
        }
    }

    function pairNewDevice() {
        PlasmaBt.LaunchApp.launchWizard();
    }

    function openSettings() {
        KCMUtils.KCMLauncher.openSystemSettings("kcm_bluetooth");
    }
}

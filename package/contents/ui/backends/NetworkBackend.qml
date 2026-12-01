import QtQuick
import org.kde.kcmutils as KCMUtils
import org.kde.kitemmodels as KItemModels
import org.kde.plasma.networkmanagement as PlasmaNM

// Wi-Fi backend (NetworkManager via plasma-nm). Shared with KdeControlPanelTahoe.
//
// Interface used by the Wi-Fi extra and its dropdown:
//   available, enabled, connected, ssid, scanning, connecting, iconName
//   networks — model (Wi-Fi only, active first), roles: ItemUniqueName, Name, ConnectionState,
//              ConnectionIcon, SecurityType, Uuid, ConnectionPath, DevicePath, SpecificPath …
//   toggle(), scan(), needsPassword(item), minPasswordLength(item), activate(item[, password]),
//   disconnect(item), isActive(item),
//   isActivating(item), openSettings()
QtObject {
    id: backend

    readonly property var enabledConnections: PlasmaNM.EnabledConnections {}
    readonly property var availableDevices: PlasmaNM.AvailableDevices {}
    readonly property var wirelessStatus: PlasmaNM.WirelessStatus {}
    readonly property var handler: PlasmaNM.Handler {}

    readonly property bool available: availableDevices.wirelessDeviceAvailable
    readonly property bool enabled: enabledConnections.wirelessEnabled && enabledConnections.wirelessHwEnabled
    readonly property string ssid: wirelessStatus.wifiSSID
    readonly property bool connected: enabled && ssid.length > 0
    readonly property bool scanning: handler.scanning

    // The bar icon: same icon logic as the built-in Networks applet (wired, Wi-Fi strength,
    // VPN, connecting …), forced to the symbolic variant.
    readonly property var connectionIcon: PlasmaNM.ConnectionIcon {}
    readonly property bool connecting: connectionIcon.connecting
    // Bundled macOS-style glyph for Wi-Fi ("wifi-0".."wifi-3", "wifi-off"), or "" when the
    // connection is not Wi-Fi (wired, VPN …): then the theme icon `iconName` is used.
    readonly property string glyph: {
        const name = connectionIcon.connectionIcon || "";
        if (!enabled && available)
            return "wifi-off";
        if (name.indexOf("wireless") < 0)
            return available && !connected && name.indexOf("wired") < 0 ? "wifi-off" : "";
        if (/disconnected|offline|off$|-off-/.test(name))
            return "wifi-off";
        if (/acquiring|connecting/.test(name))
            return "wifi-1";
        if (/excellent|good|100|80|60/.test(name))
            return "wifi-3";
        if (/ok|40/.test(name))
            return "wifi-2";
        if (/weak|low|20/.test(name))
            return "wifi-1";
        return "wifi-0";
    }

    readonly property string iconName: {
        const name = connectionIcon.connectionIcon || "network-wireless-disconnected";
        return name.endsWith("-symbolic") ? name : name + "-symbolic";
    }

    readonly property var networks: KItemModels.KSortFilterProxyModel {
        sourceModel: PlasmaNM.AppletProxyModel {
            sourceModel: PlasmaNM.NetworkModel {}
        }
        filterRowCallback: (row, parent) => {
            const idx = sourceModel.index(row, 0, parent);
            return sourceModel.data(idx, sourceModel.KItemModels.KRoleNames.role("Type")) === PlasmaNM.Enums.Wireless;
        }
    }

    function toggle() {
        handler.enableWireless(!enabledConnections.wirelessEnabled);
    }

    function scan() {
        if (enabled) {
            handler.requestScan();
        }
    }

    function isActive(item) {
        return item.ConnectionState === PlasmaNM.Enums.Activated;
    }

    function isActivating(item) {
        return item.ConnectionState === PlasmaNM.Enums.Activating;
    }

    // A new network with a pre-shared key: we ask for the password ourselves.
    // Saved networks and enterprise/open networks go straight to NetworkManager.
    function needsPassword(item) {
        if (item.Uuid) {
            return false;
        }
        const t = item.SecurityType;
        return t === PlasmaNM.Enums.StaticWep || t === PlasmaNM.Enums.WpaPsk
            || t === PlasmaNM.Enums.Wpa2Psk || t === PlasmaNM.Enums.SAE;
    }

    // WPA needs 8+ characters; WEP keys can be as short as 5.
    function minPasswordLength(item) {
        return item.SecurityType === PlasmaNM.Enums.StaticWep ? 5 : 8;
    }

    function activate(item, password) {
        if (isActive(item) || isActivating(item)) {
            return;
        }
        if (item.Uuid) {
            handler.activateConnection(item.ConnectionPath, item.DevicePath, item.SpecificPath);
        } else if (password !== undefined) {
            handler.addAndActivateConnection(item.DevicePath, item.SpecificPath, password);
        } else {
            handler.addAndActivateConnection(item.DevicePath, item.SpecificPath);
        }
    }

    function disconnect(item) {
        handler.deactivateConnection(item.ConnectionPath, item.DevicePath);
    }

    function openSettings() {
        KCMUtils.KCMLauncher.openSystemSettings("kcm_networkmanagement");
    }
}

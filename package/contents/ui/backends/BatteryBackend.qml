import QtQuick
import org.kde.kcmutils as KCMUtils
import org.kde.coreaddons as KCoreAddons
import org.kde.plasma.private.battery
import org.kde.plasma.private.batterymonitor as BatteryMonitor

// Battery backend (UPower via Plasma's battery applet model, power-profiles-daemon).
//
// Interface:
//   available, percent, pluggedIn, charging, full, iconName, timeText
//   hasProfiles, profiles (["power-saver", "balanced", "performance"]), activeProfile,
//   setProfile(name), profileLabel(name), openSettings()
QtObject {
    id: backend

    readonly property var model: BatteryControlModel {}
    readonly property var profilesControl: BatteryMonitor.PowerProfilesControl {}

    readonly property bool available: model.hasInternalBatteries
    readonly property int percent: model.percent
    readonly property bool pluggedIn: model.pluggedIn
    readonly property bool charging: model.state === BatteryControlModel.Charging
    readonly property bool full: model.state === BatteryControlModel.FullyCharged
        || (pluggedIn && percent >= 100)
    readonly property real remainingMsec: model.smoothedRemainingMsec

    // battery-070-symbolic, battery-070-charging-symbolic … (steps of 10, like Breeze).
    readonly property string iconName: {
        if (!available)
            return "battery-missing-symbolic";
        const level = Math.min(100, Math.max(0, Math.round(percent / 10) * 10));
        const step = String(level).padStart(3, "0");
        return "battery-" + step + (pluggedIn ? "-charging" : "") + "-symbolic";
    }

    readonly property string timeText: {
        if (full)
            return i18n("Fully charged");
        if (remainingMsec <= 0)
            return charging ? i18n("Charging") : pluggedIn ? i18n("Not charging") : "";
        const duration = KCoreAddons.Format.formatDuration(remainingMsec, KCoreAddons.FormatTypes.HideSeconds);
        return charging ? i18n("%1 until full", duration) : i18n("%1 remaining", duration);
    }

    readonly property bool hasProfiles: profilesControl.isPowerProfileDaemonInstalled
        && profilesControl.profiles.length > 0
    readonly property var profiles: profilesControl.profiles
    readonly property string activeProfile: profilesControl.activeProfile

    function setProfile(name) {
        profilesControl.setProfile(name);
    }

    function profileLabel(name) {
        switch (name) {
        case "power-saver": return i18n("Low Power");
        case "balanced": return i18n("Balanced");
        case "performance": return i18n("High Performance");
        }
        return name;
    }

    function openSettings() {
        KCMUtils.KCMLauncher.openSystemSettings("kcm_powerdevilprofilesconfig");
    }
}

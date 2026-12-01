import QtQuick
import "../controls"

DropdownPage {
    id: page
    required property var backend

    DropdownHeader {
        title: i18n("Bluetooth")
        showSwitch: page.backend.available
        checked: page.backend.enabled
        onToggled: page.backend.toggle()
    }

    SectionLabel {
        visible: page.backend.enabled
        text: i18n("Devices")
    }
    Repeater {
        model: page.backend.enabled ? page.backend.devices : []
        delegate: ActionRow {
            required property var model
            visible: model.Paired
            badge: true
            active: model.Connected
            iconSource: model.Icon ? model.Icon + "-symbolic" : "preferences-system-bluetooth-symbolic"
            text: model.Name
            secondary: model.Connecting || model.Disconnecting
            trailingText: model.Connecting ? i18n("Connecting…")
                        : model.Disconnecting ? i18n("Disconnecting…")
                        : model.Connected && model.Battery ? model.Battery.percentage + "%" : ""
            onTriggered: page.backend.toggleDevice(model.Ubi)
        }
    }
    ActionRow {
        visible: !page.backend.enabled
        interactive: false
        secondary: true
        text: page.backend.available ? i18n("Bluetooth is off") : i18n("No Bluetooth adapter")
    }

    DropdownSeparator {}
    ActionRow {
        visible: page.backend.enabled
        text: i18n("Pair New Device…")
        onTriggered: page.closeAnd(page.backend.pairNewDevice)
    }
    ActionRow {
        text: i18n("Bluetooth Settings…")
        onTriggered: page.closeAnd(page.backend.openSettings)
    }
}

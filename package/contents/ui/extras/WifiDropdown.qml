import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.networkmanagement as PlasmaNM
import "../controls"
import "../theme"

DropdownPage {
    id: page
    required property var backend

    // Network that asked for a password (inline field under its row).
    property string passwordFor: ""
    readonly property int maxOtherNetworks: 10

    Component.onCompleted: backend.scan()
    Timer {   // keep the list fresh while the dropdown is open
        interval: 10000
        running: page.backend.enabled
        repeat: true
        onTriggered: page.backend.scan()
    }

    function signalIcon(item) {
        const s = item.Signal || 0;
        const level = s >= 80 ? "excellent" : s >= 55 ? "good" : s >= 30 ? "ok" : s > 5 ? "weak" : "none";
        return "network-wireless-signal-" + level + "-symbolic";
    }

    function choose(item) {
        if (page.backend.isActive(item)) {
            page.backend.disconnect(item);
        } else if (page.backend.needsPassword(item)) {
            page.passwordFor = page.passwordFor === item.ItemUniqueName ? "" : item.ItemUniqueName;
        } else {
            page.backend.activate(item);
        }
    }

    DropdownHeader {
        title: i18n("Wi-Fi")
        showSwitch: page.backend.available
        checked: page.backend.enabled
        onToggled: page.backend.toggle()
    }

    ActionRow {
        visible: !page.backend.available || !page.backend.enabled
        interactive: false
        secondary: true
        text: page.backend.available ? i18n("Wi-Fi is off") : i18n("No Wi-Fi adapter")
    }

    // Known (connected or connecting) network first, like macOS.
    Repeater {
        model: page.backend.enabled ? page.backend.networks : []
        delegate: ActionRow {
            required property var model
            visible: page.backend.isActive(model) || page.backend.isActivating(model)
            badge: true
            active: page.backend.isActive(model)
            iconSource: "network-wireless-symbolic"
            text: model.Name
            secondary: page.backend.isActivating(model)
            trailingText: page.backend.isActivating(model) ? i18n("Connecting…") : ""
            trailingIcon: model.SecurityType !== PlasmaNM.Enums.NoneSecurity ? "object-locked-symbolic" : ""
            onTriggered: page.choose(model)
        }
    }

    SectionLabel {
        visible: page.backend.enabled
        text: i18n("Other Networks")
    }

    Repeater {
        model: page.backend.enabled ? page.backend.networks : []
        delegate: ColumnLayout {
            id: other
            required property var model
            required property int index
            readonly property bool shown: !page.backend.isActive(model) && !page.backend.isActivating(model)
                                          && index < page.maxOtherNetworks + 1
            visible: shown
            Layout.fillWidth: true
            spacing: 0

            ActionRow {
                badge: true
                iconSource: page.signalIcon(other.model)
                text: other.model.Name
                trailingIcon: other.model.SecurityType !== PlasmaNM.Enums.NoneSecurity ? "object-locked-symbolic" : ""
                onTriggered: page.choose(other.model)
            }

            RowLayout {
                visible: page.passwordFor === other.model.ItemUniqueName
                Layout.fillWidth: true
                Layout.leftMargin: Tokens.menuRowPadding + Tokens.dropdownBadge + 8
                Layout.rightMargin: Tokens.menuRowPadding
                Layout.bottomMargin: 4
                spacing: 6

                PlasmaComponents3.TextField {
                    id: password
                    Layout.fillWidth: true
                    echoMode: TextInput.Password
                    placeholderText: i18n("Password")
                    onVisibleChanged: if (visible) forceActiveFocus()
                    onAccepted: join.clicked()
                }
                PlasmaComponents3.Button {
                    id: join
                    text: i18n("Join")
                    enabled: password.text.length >= page.backend.minPasswordLength(other.model)
                    onClicked: {
                        page.backend.activate(other.model, password.text);
                        page.passwordFor = "";
                    }
                }
            }
        }
    }

    DropdownSeparator {}
    ActionRow {
        text: i18n("Wi-Fi Settings…")
        onTriggered: page.closeAnd(page.backend.openSettings)
    }
}

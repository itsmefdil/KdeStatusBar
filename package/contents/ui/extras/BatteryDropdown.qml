import QtQuick
import "../controls"

DropdownPage {
    id: page
    required property var backend

    DropdownHeader {
        title: i18n("Battery")
        trailingText: page.backend.percent + "%"
    }
    ActionRow {
        interactive: false
        secondary: true
        text: page.backend.pluggedIn ? i18n("Power Source: Power Adapter") : i18n("Power Source: Battery")
    }
    ActionRow {
        visible: page.backend.timeText !== ""
        interactive: false
        secondary: true
        text: page.backend.timeText
    }

    DropdownSeparator { visible: page.backend.hasProfiles }
    SectionLabel {
        visible: page.backend.hasProfiles
        text: i18n("Energy Mode")
    }
    Repeater {
        model: page.backend.hasProfiles ? page.backend.profiles : []
        delegate: ActionRow {
            required property string modelData
            checkType: "radio"
            checked: page.backend.activeProfile === modelData
            text: page.backend.profileLabel(modelData)
            onTriggered: page.backend.setProfile(modelData)
        }
    }

    DropdownSeparator {}
    ActionRow {
        text: i18n("Battery Settings…")
        onTriggered: page.closeAnd(page.backend.openSettings)
    }
}

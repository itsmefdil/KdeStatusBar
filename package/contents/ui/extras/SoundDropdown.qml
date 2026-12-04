import QtQuick
import QtQuick.Layouts
import org.kde.plasma.private.volume
import "../controls"
import "../theme"

DropdownPage {
    id: page
    required property var backend

    DropdownHeader { title: i18n("Sound") }

    Item {
        Layout.fillWidth: true
        implicitHeight: slider.implicitHeight + 8
        StatusSlider {
            id: slider
            x: Tokens.menuRowPadding
            width: parent.width - 2 * Tokens.menuRowPadding
            anchors.verticalCenter: parent.verticalCenter
            iconName: page.backend.iconName
            enabled: page.backend.available
            accessibleName: i18n("Volume")
            value: page.backend.volume
            onMoved: page.backend.setVolume(value)
            focus: true
        }
    }

    DropdownSeparator {}
    SectionLabel { text: i18n("Output") }
    Repeater {
        model: page.backend.outputs
        delegate: ActionRow {
            required property var model
            checkType: "radio"
            checked: model.Default
            text: model.Description
            onTriggered: page.backend.setDefaultOutput(model.PulseObject)
        }
    }

    DropdownSeparator {}
    SectionLabel { text: i18n("Input") }
    Item {
        Layout.fillWidth: true
        visible: page.backend.inputAvailable
        implicitHeight: inputSlider.implicitHeight + 8
        StatusSlider {
            id: inputSlider
            x: Tokens.menuRowPadding
            width: parent.width - 2 * Tokens.menuRowPadding
            anchors.verticalCenter: parent.verticalCenter
            iconName: page.backend.inputIconName
            accessibleName: i18n("Input Volume")
            value: page.backend.inputVolume
            onMoved: page.backend.setInputVolume(value)
        }
    }
    ActionRow {
        visible: page.backend.inputAvailable
        checkType: "check"
        checked: page.backend.inputMuted
        text: i18n("Mute Microphone")
        onTriggered: page.backend.toggleInputMute()
    }
    Repeater {
        model: page.backend.inputs
        delegate: ActionRow {
            required property var model
            checkType: "radio"
            checked: model.Default
            text: model.Description
            onTriggered: page.backend.setDefaultInput(model.PulseObject)
        }
    }
    ActionRow {
        visible: !page.backend.inputAvailable
        interactive: false
        secondary: true
        text: i18n("No input devices")
    }

    DropdownSeparator {}
    ActionRow {
        text: i18n("Sound Settings…")
        onTriggered: page.closeAnd(page.backend.openSettings)
    }
}

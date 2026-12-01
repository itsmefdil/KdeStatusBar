import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "../theme"

// One clickable dropdown row, styled like the app menus (MenuRow):
//   [✓ / ●] [icon or round badge] text …… trailing text / icon
// `badge` draws the icon in a circle that turns accent-colored when `active` (macOS network
// and device rows).
Item {
    id: row

    property string text
    property var iconSource: ""
    property bool badge: false
    property bool active: false
    property string checkType: ""            // "", "check", "radio"
    property bool checked: false
    property string trailingText: ""
    property var trailingIcon: ""
    property bool interactive: true
    property bool secondary: false           // dimmed text (e.g. "Connecting…" rows)

    signal triggered()

    readonly property bool highlighted: interactive && enabled && hover.hovered
    readonly property color fg: highlighted ? Tokens.menuRowHoverText : Tokens.textColor

    Layout.fillWidth: true
    implicitHeight: badge ? Tokens.dropdownRowHeight + 4 : Tokens.menuRowHeight
    implicitWidth: 2 * Tokens.menuRowPadding + label.implicitWidth
                   + (checkType ? Tokens.menuColumn : 0)
                   + (row.iconSource ? (badge ? Tokens.dropdownBadge : 16) + 8 : 0)
                   + (trailing.visible ? trailing.implicitWidth + 12 : 0)

    Accessible.role: checkType ? (checkType === "radio" ? Accessible.RadioButton : Accessible.CheckBox) : Accessible.MenuItem
    Accessible.name: text
    Accessible.checked: checked

    Rectangle {
        anchors.fill: parent
        radius: Tokens.menuRowRadius
        color: Tokens.menuRowHover
        visible: row.highlighted
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Tokens.menuRowPadding
        anchors.rightMargin: Tokens.menuRowPadding
        spacing: 8
        opacity: row.enabled ? 1 : 0.4

        Item {
            visible: row.checkType !== ""
            Layout.preferredWidth: Tokens.menuColumn - 8
            Layout.fillHeight: true
            Kirigami.Icon {
                anchors.centerIn: parent
                width: 12
                height: 12
                visible: row.checked && row.checkType === "check"
                source: "checkmark-symbolic"
                isMask: true
                color: row.fg
            }
            Rectangle {
                anchors.centerIn: parent
                width: 6
                height: 6
                radius: 3
                visible: row.checked && row.checkType === "radio"
                color: row.fg
            }
        }

        Rectangle {
            visible: row.badge && !!row.iconSource
            Layout.preferredWidth: Tokens.dropdownBadge
            Layout.preferredHeight: Tokens.dropdownBadge
            radius: width / 2
            color: row.active ? Tokens.accent : Tokens.badgeOff
            Kirigami.Icon {
                anchors.centerIn: parent
                width: 14
                height: 14
                source: row.iconSource
                isMask: true
                color: row.active ? Tokens.menuRowHoverText : Tokens.textColor
            }
        }

        Kirigami.Icon {
            visible: !row.badge && !!row.iconSource
            Layout.preferredWidth: 16
            Layout.preferredHeight: 16
            source: row.iconSource
            isMask: true
            color: row.fg
        }

        Text {
            id: label
            Layout.fillWidth: true
            text: row.text
            color: row.secondary && !row.highlighted ? Tokens.textSecondary : row.fg
            font: Kirigami.Theme.defaultFont
            elide: Text.ElideRight
            textFormat: Text.PlainText
        }

        Item {
            id: trailing
            visible: row.trailingText !== "" || !!row.trailingIcon
            implicitWidth: trailingLabel.visible ? trailingLabel.implicitWidth : 14
            implicitHeight: 14
            Text {
                id: trailingLabel
                visible: row.trailingText !== ""
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: row.trailingText
                color: row.highlighted ? row.fg : Tokens.textSecondary
                font: Kirigami.Theme.defaultFont
            }
            Kirigami.Icon {
                visible: !trailingLabel.visible
                anchors.fill: parent
                source: row.trailingIcon
                isMask: true
                color: row.highlighted ? row.fg : Tokens.textSecondary
            }
        }
    }

    HoverHandler { id: hover; enabled: row.interactive }
    TapHandler {
        enabled: row.interactive && row.enabled
        onTapped: row.triggered()
    }
}

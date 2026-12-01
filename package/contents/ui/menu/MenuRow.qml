import QtQuick
import org.kde.kirigami as Kirigami
import "../theme"

// One dbusmenu entry: [check] [icon] label ........ shortcut [›]
Item {
    id: row

    required property int index
    required property var model          // roles of DBusMenuModel
    property bool showCheckColumn: false
    property bool showIconColumn: false
    property bool highlighted: false

    readonly property bool isSeparator: model.isSeparator
    readonly property bool selectable: !isSeparator && model.enabled
    readonly property color fg: highlighted && selectable ? Tokens.menuRowHoverText : Tokens.textColor

    signal hovered()
    signal clicked()

    height: isSeparator ? Tokens.menuSeparatorHeight : Tokens.menuRowHeight
    implicitWidth: isSeparator ? 0
        : 2 * Tokens.menuRowPadding
          + (showCheckColumn ? Tokens.menuColumn : 0)
          + (showIconColumn ? Tokens.menuColumn + 4 : 0)
          + label.implicitWidth
          + (shortcut.text ? Tokens.menuShortcutGap + shortcut.implicitWidth : 0)
          + (model.hasSubmenu ? Tokens.menuShortcutGap : 0)

    Accessible.role: isSeparator ? Accessible.Separator : Accessible.MenuItem
    Accessible.name: model.label

    Rectangle {
        visible: row.isSeparator
        anchors.verticalCenter: parent.verticalCenter
        x: Tokens.menuRowPadding
        width: parent.width - 2 * Tokens.menuRowPadding
        height: 1
        color: Tokens.separator
    }

    Rectangle {
        anchors.fill: parent
        radius: Tokens.menuRowRadius
        color: Tokens.menuRowHover
        visible: row.highlighted && row.selectable
    }

    Row {
        visible: !row.isSeparator
        anchors.fill: parent
        anchors.leftMargin: Tokens.menuRowPadding
        anchors.rightMargin: Tokens.menuRowPadding
        opacity: row.model.enabled ? 1 : 0.4

        Item {
            visible: row.showCheckColumn
            width: Tokens.menuColumn
            height: parent.height
            Kirigami.Icon {
                anchors.centerIn: parent
                width: 12
                height: 12
                visible: row.model.checked && row.model.toggleType === "checkmark"
                source: "checkmark-symbolic"
                isMask: true
                color: row.fg
            }
            Rectangle {   // radio = small dot, like macOS
                anchors.centerIn: parent
                width: 6
                height: 6
                radius: 3
                visible: row.model.checked && row.model.toggleType === "radio"
                color: row.fg
            }
        }

        Item {
            visible: row.showIconColumn
            width: Tokens.menuColumn + 4
            height: parent.height
            Kirigami.Icon {
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                source: row.model.hasIcon ? row.model.icon : ""
            }
        }

        Text {
            id: label
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - x - (shortcut.text ? shortcut.implicitWidth + Tokens.menuShortcutGap : 0)
                   - (row.model.hasSubmenu ? Tokens.menuShortcutGap : 0)
            text: row.model.label
            color: row.fg
            font: Kirigami.Theme.defaultFont
            elide: Text.ElideRight
            textFormat: Text.PlainText
        }
    }

    Text {
        id: shortcut
        visible: !row.isSeparator && text !== ""
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: Tokens.menuRowPadding + (row.model.hasSubmenu ? Tokens.menuShortcutGap : 0)
        text: row.isSeparator ? "" : row.model.shortcut
        color: row.highlighted && row.selectable ? row.fg : Tokens.textSecondary
        font: Kirigami.Theme.defaultFont
        opacity: row.model.enabled ? 1 : 0.4
    }

    Kirigami.Icon {
        visible: !row.isSeparator && row.model.hasSubmenu
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: Tokens.menuRowPadding - 2
        width: 12
        height: 12
        source: "go-next-symbolic"
        isMask: true
        color: row.fg
    }

    HoverHandler {
        enabled: row.selectable
        onHoveredChanged: if (hovered) row.hovered()
    }
    TapHandler {
        enabled: row.selectable
        onTapped: row.clicked()
    }
}

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import "../theme"

// "Wi-Fi                     [switch]"  /  "Battery                  87%"
Item {
    id: header

    property string title
    property string trailingText: ""
    property bool showSwitch: false
    property bool checked: false
    signal toggled(bool checked)

    Layout.fillWidth: true
    implicitHeight: Math.max(Tokens.dropdownRowHeight, toggle.visible ? toggle.implicitHeight : 0) + 4

    Text {
        anchors.left: parent.left
        anchors.leftMargin: Tokens.menuRowPadding
        anchors.verticalCenter: parent.verticalCenter
        text: header.title
        color: Tokens.textColor
        font.family: Kirigami.Theme.defaultFont.family
        font.pointSize: Kirigami.Theme.defaultFont.pointSize
        font.weight: Font.Bold
    }

    Text {
        visible: header.trailingText !== ""
        anchors.right: parent.right
        anchors.rightMargin: Tokens.menuRowPadding
        anchors.verticalCenter: parent.verticalCenter
        text: header.trailingText
        color: Tokens.textSecondary
        font: Kirigami.Theme.defaultFont
    }

    PlasmaComponents3.Switch {
        id: toggle
        visible: header.showSwitch
        anchors.right: parent.right
        anchors.rightMargin: Tokens.menuRowPadding - 4
        anchors.verticalCenter: parent.verticalCenter
        checked: header.checked
        onToggled: header.toggled(checked)
        Accessible.name: i18n("%1 on/off", header.title)
    }
}

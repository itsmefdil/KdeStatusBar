import QtQuick
import QtQuick.Layouts
import "../theme"

Item {
    Layout.fillWidth: true
    implicitHeight: Tokens.menuSeparatorHeight
    Rectangle {
        x: Tokens.menuRowPadding
        width: parent.width - 2 * Tokens.menuRowPadding
        anchors.verticalCenter: parent.verticalCenter
        height: 1
        color: Tokens.separator
    }
}

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "../theme"

// Small secondary heading inside a dropdown ("Output", "Other Networks").
Text {
    Layout.fillWidth: true
    leftPadding: Tokens.menuRowPadding
    topPadding: 4
    bottomPadding: 2
    color: Tokens.textSecondary
    font.family: Kirigami.Theme.smallFont.family
    font.pointSize: Kirigami.Theme.smallFont.pointSize
    font.weight: Font.DemiBold
    elide: Text.ElideRight
}

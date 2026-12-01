import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import "../theme"

// A native bar item (battery, Wi-Fi, sound …): symbolic icon, optional text, and a dropdown.
MouseArea {
    id: button

    property string iconName
    property string label: ""                 // e.g. "87%" next to the battery
    property Component dropdown: null
    property var backend: null                // passed to the dropdown
    property string toolTip: ""
    property string toolTipSub: ""
    property int iconSize: Tokens.iconSize
    property real iconScale: 1
    property real iconOpacity: 1              // e.g. Bluetooth off
    property Component glyph: null            // custom drawing instead of an icon (battery)
    property bool menuOpen: false
    property bool anyMenuOpen: false

    signal openRequested()
    signal middleClicked()
    signal wheelMoved(int delta)

    width: (glyphLoader.item ? (glyphLoader.item as Item).implicitWidth : Math.round(iconSize * iconScale))
           + 2 * Tokens.itemPadding + (labelText.visible ? labelText.implicitWidth + 5 : 0)
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

    Accessible.role: Accessible.Button
    Accessible.name: toolTip

    onClicked: mouse => {
        if (mouse.button === Qt.MiddleButton)
            middleClicked();
        else
            openRequested();
    }
    onContainsMouseChanged: if (containsMouse && anyMenuOpen && !menuOpen) openRequested()
    onWheel: wheel => wheelMoved(wheel.angleDelta.y || -wheel.angleDelta.x)

    Rectangle {
        anchors.fill: parent
        anchors.topMargin: Tokens.highlightInset
        anchors.bottomMargin: Tokens.highlightInset
        radius: Tokens.highlightRadius
        color: button.menuOpen || button.containsPress ? Tokens.highlightOpen : Tokens.highlight
        opacity: button.menuOpen || button.containsMouse ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Tokens.fast; easing.type: Easing.OutCubic } }
    }

    Row {
        anchors.centerIn: parent
        spacing: 4

        Text {
            id: labelText
            visible: button.label !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: button.label
            color: Tokens.iconColor
            // Menu bar text uses the system font size, like the clock next to it.
            font.family: Kirigami.Theme.defaultFont.family
            font.pointSize: Kirigami.Theme.defaultFont.pointSize
            font.features: { "tnum": 1 }   // digits do not jump while the value changes
        }

        Loader {
            id: glyphLoader
            active: button.glyph !== null
            sourceComponent: button.glyph
            anchors.verticalCenter: parent.verticalCenter
        }

        Kirigami.Icon {
            visible: !glyphLoader.active
            roundToIconSize: false   // draw at the exact size (default rounds 18 px down to 16)
            opacity: button.iconOpacity
            width: Math.round(button.iconSize * button.iconScale)
            height: width
            anchors.verticalCenter: parent.verticalCenter
            source: button.iconName
            isMask: true
            color: Tokens.iconColor
        }
    }

    PlasmaCore.ToolTipArea {
        anchors.fill: parent
        active: !button.anyMenuOpen
        mainText: button.toolTip
        subText: button.toolTipSub
    }
}

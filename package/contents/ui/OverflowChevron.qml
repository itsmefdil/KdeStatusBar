import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import "theme"

// "‹" in front of the visible icons: the bar's handle. Left click expands the hidden icons
// inline (Bartender style); right click opens the widget settings, because every other
// spot of the bar belongs to an app and its right-click menu.
MouseArea {
    id: chevron

    property bool expanded: false
    property bool hasHidden: false
    property int iconSize: Tokens.iconSize

    signal toggled()

    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton) {
            const configure = Plasmoid.internalAction("configure");
            if (configure)
                configure.trigger();
        } else if (hasHidden) {
            toggled();
        }
    }

    Accessible.role: Accessible.Button
    Accessible.name: !hasHidden ? i18n("Status Bar settings")
                   : expanded ? i18n("Hide icons") : i18n("Show hidden icons")

    Rectangle {
        anchors.fill: parent
        anchors.topMargin: Tokens.highlightInset
        anchors.bottomMargin: Tokens.highlightInset
        radius: Tokens.highlightRadius
        color: chevron.containsPress ? Tokens.highlightOpen : Tokens.highlight
        opacity: chevron.containsMouse ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Tokens.fast; easing.type: Easing.OutCubic } }
    }

    Kirigami.Icon {
        roundToIconSize: false   // draw at the exact size (default rounds 18 px down to 16)
        anchors.centerIn: parent
        width: Math.round(chevron.iconSize * 0.75)
        height: width
        source: "go-previous-symbolic"
        isMask: true
        color: Tokens.iconColor
        opacity: chevron.hasHidden ? 1 : 0.4
        rotation: chevron.expanded ? 180 : 0
        Behavior on rotation { NumberAnimation { duration: Tokens.slide; easing.type: Easing.OutCubic } }
    }

    PlasmaCore.ToolTipArea {
        anchors.fill: parent
        mainText: chevron.hasHidden ? chevron.Accessible.name : i18n("No hidden icons")
        subText: i18n("Right-click for Status Bar settings")
    }
}

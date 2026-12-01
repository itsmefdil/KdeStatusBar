import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import "theme"

// One app icon. Mouse mapping follows docs/DESIGN.md §2.1.
MouseArea {
    id: button

    required property string entry
    required property string itemKey
    required property string itemId
    required property string title
    required property string status
    required property var icon
    required property var attentionIcon
    required property bool iconIsMonochrome
    required property bool iconIsSymbolic
    required property var iconMask
    required property var iconAccent
    required property string toolTipTitle
    required property string toolTipText
    required property bool itemIsMenu
    required property bool hasMenu
    required property string menuPath
    required property string service

    property bool menuOpen: false         // our menu for this item is showing
    property bool anyMenuOpen: false      // some bar menu is showing
    property string monochromeMode: "auto"
    property int iconSize: Tokens.iconSize

    readonly property bool needsAttention: status === "NeedsAttention"
    // Symbolic theme icons are recolored by Kirigami (text follows the theme, accent dots stay),
    // so "auto" only masks grayscale pixmaps/app icons.
    readonly property bool tinted: monochromeMode === "all"
        || (monochromeMode === "auto" && iconIsMonochrome && !iconIsSymbolic)
    // Gray glyph + colored accent (e.g. an unread dot): tint the glyph, keep the accent.
    readonly property bool split: monochromeMode === "auto" && !needsAttention && !!iconMask

    signal activateRequested(int x, int y)
    signal secondaryActivateRequested(int x, int y)
    signal menuRequested(int x, int y)
    signal scrollRequested(int delta, string orientation)

    width: iconSize + 2 * Tokens.itemPadding
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

    Accessible.name: toolTipTitle || title
    Accessible.role: Accessible.Button

    // Global position under the icon, where the app should place anything it opens.
    function anchorPoint() {
        const p = button.mapToGlobal(button.width / 2, button.height);
        return Qt.point(Math.round(p.x), Math.round(p.y));
    }

    onClicked: mouse => {
        const p = anchorPoint();
        if (mouse.button === Qt.MiddleButton)
            secondaryActivateRequested(p.x, p.y);
        else if (mouse.button === Qt.RightButton || itemIsMenu)
            menuRequested(p.x, p.y);
        else
            activateRequested(p.x, p.y);
    }

    // macOS menu bar: while one menu is open, pointing at another item opens its menu.
    onContainsMouseChanged: {
        if (containsMouse && anyMenuOpen && !menuOpen && hasMenu) {
            const p = anchorPoint();
            menuRequested(p.x, p.y);
        }
    }

    onWheel: wheel => {
        if (wheel.angleDelta.y !== 0)
            scrollRequested(wheel.angleDelta.y, "vertical");
        else if (wheel.angleDelta.x !== 0)
            scrollRequested(wheel.angleDelta.x, "horizontal");
    }

    Rectangle {
        anchors.fill: parent
        anchors.topMargin: Tokens.highlightInset
        anchors.bottomMargin: Tokens.highlightInset
        radius: Tokens.highlightRadius
        color: button.menuOpen || button.containsPress ? Tokens.highlightOpen : Tokens.highlight
        opacity: button.menuOpen || button.containsMouse ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Tokens.fast; easing.type: Easing.OutCubic } }
    }

    Kirigami.Icon {
        roundToIconSize: false   // draw at the exact size (default rounds 18 px down to 16)
        id: iconItem
        anchors.centerIn: parent
        width: button.iconSize
        height: button.iconSize
        source: button.needsAttention && button.attentionIcon ? button.attentionIcon
              : button.split ? button.iconMask : button.icon
        // Template-style tinting: grayscale icons follow the panel text color (light/dark).
        isMask: button.tinted || button.split
        color: Tokens.iconColor
        active: button.containsMouse
    }

    Kirigami.Icon {
        roundToIconSize: false   // draw at the exact size (default rounds 18 px down to 16)
        visible: button.split
        anchors.fill: iconItem
        source: button.split ? button.iconAccent : ""
        active: button.containsMouse
    }

    // NeedsAttention: small accent dot at the icon's top-right corner.
    Rectangle {
        visible: button.needsAttention
        width: 6
        height: 6
        radius: 3
        x: iconItem.x + iconItem.width - width / 2 - 1
        y: iconItem.y - height / 2 + 1
        color: Kirigami.Theme.highlightColor
        border.width: 1
        border.color: Kirigami.Theme.backgroundColor
    }

    PlasmaCore.ToolTipArea {
        anchors.fill: parent
        active: !button.menuOpen && !button.anyMenuOpen
        mainText: button.toolTipTitle || button.title
        subText: button.toolTipText
        textFormat: Text.RichText
    }
}

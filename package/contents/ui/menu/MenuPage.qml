import QtQuick
import org.kde.kirigami as Kirigami
import io.github.itsmefdil.statusbar
import "../theme"

// One menu level. The root page has parentId 0; a submenu page adds a back row on top.
FocusScope {
    id: page

    required property string service
    required property string menuPath
    property int parentId: 0
    property string title: ""         // non-empty on submenu pages
    property var popup: null           // MenuPopup, for submenus and closing
    // Size to keep until the items arrived (used when switching between bar items).
    property real placeholderWidth: 0
    property real placeholderHeight: 0

    property bool isReady: false
    property int currentIndex: -1
    property real widest: 0
    property real contentHeight: 0     // computed, not Column.implicitHeight (that lags a frame)
    readonly property bool isSubmenu: title !== ""
    readonly property real menuWidth: Math.min(Tokens.menuMaxWidth, Math.max(Tokens.menuMinWidth, widest))

    signal ready()

    implicitWidth: !isReady && placeholderWidth > 0 ? placeholderWidth
                   : menuWidth + 2 * Tokens.menuPadding
    implicitHeight: !isReady && placeholderHeight > 0 ? placeholderHeight
                    : Math.min(contentHeight, Tokens.menuMaxHeight) + 2 * Tokens.menuPadding

    DBusMenuModel {
        id: menu
        service: page.service
        menuPath: page.menuPath
        parentId: page.parentId
        // The Repeater rebuilds its rows on reset; finish in the next tick so the size
        // is final before the window shows (otherwise it opens tiny and then jumps).
        onLayoutChanged: Qt.callLater(page.finishLayout)
    }
    Component.onCompleted: menu.opened()
    Component.onDestruction: menu.closed()

    function finishLayout() {
        recalc();
        if (!isReady) {
            isReady = true;
            ready();
        }
    }

    function recalc() {
        let w = header.visible ? header.implicitWidth : 0;
        let h = header.height;
        for (let i = 0; i < rows.count; ++i) {
            const it = rows.itemAt(i) as MenuRow;
            if (it) {
                w = Math.max(w, it.implicitWidth);
                h += it.height;
            }
        }
        if (rows.count === 0)
            h += Tokens.menuRowHeight;   // "No actions" placeholder
        widest = Math.ceil(w);
        contentHeight = h;
    }

    function activate(i) {
        const it = rows.itemAt(i) as MenuRow;
        if (!it || !it.selectable)
            return;
        if (it.model.hasSubmenu) {
            popup.pushSubmenu(it.model.itemId, it.model.label);
        } else {
            menu.trigger(i);
            popup.close();
        }
    }

    // Move the keyboard selection, skipping separators and disabled rows.
    function move(step) {
        if (rows.count === 0)
            return;
        let i = currentIndex >= 0 ? currentIndex : (step > 0 ? -1 : rows.count);
        for (let n = 0; n < rows.count; ++n) {
            i = (i + step + rows.count) % rows.count;
            const it = rows.itemAt(i) as MenuRow;
            if (it && it.selectable) {
                currentIndex = i;
                return;
            }
        }
    }

    Keys.onUpPressed: move(-1)
    Keys.onDownPressed: move(1)
    Keys.onRightPressed: if (currentIndex >= 0 && (rows.itemAt(currentIndex) as MenuRow).model.hasSubmenu) activate(currentIndex)
    Keys.onLeftPressed: if (isSubmenu) popup.back()
    Keys.onEscapePressed: popup.back()
    Keys.onReturnPressed: activate(currentIndex)
    Keys.onEnterPressed: activate(currentIndex)
    Keys.onSpacePressed: activate(currentIndex)

    Flickable {
        id: flick
        x: Tokens.menuPadding
        y: Tokens.menuPadding
        width: page.menuWidth
        height: page.implicitHeight - 2 * Tokens.menuPadding
        contentHeight: page.contentHeight
        interactive: contentHeight > height
        clip: interactive
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: content
            width: page.menuWidth

            // Submenu header: "‹ Title", click or ← to go back.
            Item {
                id: header
                visible: page.isSubmenu
                width: parent.width
                height: visible ? Tokens.menuRowHeight + Tokens.menuSeparatorHeight : 0
                implicitWidth: 2 * Tokens.menuRowPadding + 16 + headerLabel.implicitWidth

                Rectangle {
                    width: parent.width
                    height: Tokens.menuRowHeight
                    radius: Tokens.menuRowRadius
                    color: Tokens.highlight
                    visible: headerHover.hovered
                }
                Kirigami.Icon {
                    x: Tokens.menuRowPadding - 2
                    y: (Tokens.menuRowHeight - height) / 2
                    width: 12
                    height: 12
                    source: "go-previous-symbolic"
                    isMask: true
                    color: Tokens.textColor
                }
                Text {
                    id: headerLabel
                    x: Tokens.menuRowPadding + 16
                    height: Tokens.menuRowHeight
                    verticalAlignment: Text.AlignVCenter
                    text: page.title
                    color: Tokens.textColor
                    font.family: Kirigami.Theme.defaultFont.family
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    width: parent.width - x - Tokens.menuRowPadding
                }
                Rectangle {
                    y: Tokens.menuRowHeight + (Tokens.menuSeparatorHeight - 1) / 2
                    x: Tokens.menuRowPadding
                    width: parent.width - 2 * Tokens.menuRowPadding
                    height: 1
                    color: Tokens.separator
                }
                HoverHandler { id: headerHover }
                TapHandler { onTapped: page.popup.back() }
            }

            Repeater {
                id: rows
                model: menu
                delegate: MenuRow {
                    width: content.width
                    showCheckColumn: menu.hasCheckable
                    showIconColumn: menu.hasIcons
                    highlighted: page.currentIndex === index
                    onHovered: page.currentIndex = index
                    onClicked: page.activate(index)
                    onImplicitWidthChanged: Qt.callLater(page.recalc)
                }
            }

            Text {   // shown when the app returned an empty menu
                visible: page.isReady && rows.count === 0
                width: parent.width
                height: Tokens.menuRowHeight
                leftPadding: Tokens.menuRowPadding
                verticalAlignment: Text.AlignVCenter
                text: i18n("No actions")
                color: Tokens.textSecondary
                font: Kirigami.Theme.defaultFont
            }
        }
    }
}

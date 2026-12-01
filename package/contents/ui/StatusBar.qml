import QtQuick
import org.kde.plasma.plasmoid
import io.github.itsmefdil.statusbar
import "theme"
import "menu"
import "backends"
import "extras"

// [hidden icons (slide in)] [‹] [visible icons] + the shared menu window.
Item {
    id: bar

    readonly property var cfg: Plasmoid.configuration
    readonly property bool menuOpen: menuPopup.visible
    property bool expanded: false

    // Automatic size: 90% of the height the panel gives the widget (thickness minus margins),
    // rounded to an even number. Measured on a 30 px panel: the widget gets 22 px → 20 px icons,
    // the same size as KdeControlPanelTahoe's glyph next to it (its panel icon size 90%).
    readonly property int iconSize: cfg.iconSize > 0 ? cfg.iconSize
        : Math.max(14, Math.min(28, 2 * Math.round(height * 0.9 / 2)))

    function glyph(name) {
        return Qt.resolvedUrl("../icons/sb-" + name + ".svg");
    }

    implicitWidth: overflowClip.width + chevron.width + bar.cfg.itemSpacing + visibleList.contentWidth
                   + (extrasRow.implicitWidth > 0 ? bar.cfg.itemSpacing + extrasRow.implicitWidth : 0)
    implicitHeight: Tokens.iconSize   // the panel sets the real height

    SniItemsModel {
        id: sniModel
        onActivateUnsupported: entry => {
            const button = bar.buttonFor(entry);
            if (button)
                bar.openMenu(button, button.mapToGlobal(button.width / 2, button.height));
        }
    }

    SniProxyModel {
        id: visibleModel
        items: sniModel
        section: SniProxyModel.Visible
        itemOrder: bar.cfg.itemOrder
        hiddenItems: bar.cfg.hiddenItems
        neverItems: bar.cfg.neverItems
    }

    SniProxyModel {
        id: overflowModel
        items: sniModel
        section: SniProxyModel.Overflow
        itemOrder: bar.cfg.itemOrder
        hiddenItems: bar.cfg.hiddenItems
        neverItems: bar.cfg.neverItems
        onCountChanged: if (count === 0) bar.expanded = false
    }

    // Remember every app ever seen, so the settings page can list apps that are not running.
    Instantiator {
        model: sniModel
        delegate: QtObject {
            required property string itemKey
            required property string title
            // Not the tooltip title: it often carries live data ("Telegram (12)").
            Component.onCompleted: bar.remember(itemKey, bar.displayName(itemKey, title))
        }
    }

    // "Slack_status_icon_1" -> "Slack status icon" for apps without a Title.
    function displayName(key, title) {
        if (title)
            return title;
        return key.replace(/_\d+$/, "").replace(/[_-]+/g, " ").trim();
    }

    function remember(key, title) {
        if (!key)
            return;
        const known = cfg.knownItems.slice();
        const entry = key + "\t" + title;
        const i = known.findIndex(e => e === key || e.startsWith(key + "\t"));
        if (i >= 0 && known[i] === entry)
            return;
        if (i >= 0)
            known[i] = entry;   // title changed
        else
            known.push(entry);
        cfg.knownItems = known;
    }

    function buttonFor(entry) {
        for (const list of [visibleList, overflowList]) {
            for (let i = 0; i < list.count; ++i) {
                const b = list.itemAtIndex(i) as SniButton;
                if (b && b.entry === entry)
                    return b;
            }
        }
        return null;
    }

    // Our own menu when the app exports one; otherwise ask the app to draw its own.
    function openMenu(button, globalPos) {
        if (button.hasMenu)
            menuPopup.openFor(button, button.service, button.menuPath);
        else
            sniModel.contextMenu(button.entry, Math.round(globalPos.x), Math.round(globalPos.y));
    }

    MenuPopup {
        id: menuPopup
        location: Plasmoid.location
    }

    Backends {
        id: backends
        enabledExtras: bar.cfg.extras
        onAboutToRemove: backend => {
            const button = menuPopup.button as ExtraButton;
            if (button && button.backend === backend)
                menuPopup.dismissNow();
        }
    }

    function openExtra(button) {
        menuPopup.openContent(button, button.dropdown, { backend: button.backend });
    }

    // Collapse the expanded overflow after a while without the pointer on the bar.
    HoverHandler { id: barHover }
    Timer {
        interval: Math.max(1, bar.cfg.autoCollapse) * 1000
        running: bar.expanded && bar.cfg.autoCollapse > 0 && !barHover.hovered && !bar.menuOpen
        onTriggered: bar.expanded = false
    }

    Component {
        id: buttonDelegate
        SniButton {
            id: button
            height: ListView.view.height
            iconSize: bar.iconSize
            menuOpen: menuPopup.visible && menuPopup.button === button
            anyMenuOpen: bar.menuOpen
            monochromeMode: bar.cfg.keepColorItems.includes(itemKey) ? "none" : bar.cfg.monochromeMode

            onActivateRequested: (x, y) => sniModel.activate(entry, x, y, Window.window)
            onSecondaryActivateRequested: (x, y) => sniModel.secondaryActivate(entry, x, y, Window.window)
            onScrollRequested: (delta, orientation) => sniModel.scroll(entry, delta, orientation)
            onMenuRequested: (x, y) => bar.openMenu(button, Qt.point(x, y))
        }
    }

    component BarList: ListView {
        orientation: ListView.Horizontal
        interactive: false
        spacing: bar.cfg.itemSpacing
        delegate: buttonDelegate

        // New icons fade and grow in, removed ones fade out, neighbours slide (DESIGN §6.4).
        add: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Tokens.slide; easing.type: Easing.OutCubic }
                NumberAnimation { property: "scale"; from: 0.6; to: 1; duration: Tokens.slide; easing.type: Easing.OutCubic }
            }
        }
        remove: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: Tokens.normal; easing.type: Easing.OutCubic }
        }
        displaced: Transition {
            NumberAnimation { property: "x"; duration: Tokens.slide; easing.type: Easing.OutCubic }
        }
    }

    // Hidden icons, revealed by sliding the clip open to the left of the chevron.
    Item {
        id: overflowClip
        height: parent.height
        width: bar.expanded ? overflowList.contentWidth + bar.cfg.itemSpacing : 0
        clip: true
        Behavior on width { NumberAnimation { duration: Tokens.slide; easing.type: Easing.OutCubic } }

        BarList {
            id: overflowList
            anchors.right: parent.right
            anchors.rightMargin: bar.cfg.itemSpacing
            width: contentWidth
            height: parent.height
            model: overflowModel
            opacity: bar.expanded ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Tokens.slide; easing.type: Easing.OutCubic } }
        }
    }

    OverflowChevron {
        id: chevron
        anchors.left: overflowClip.right
        height: parent.height
        hasHidden: overflowModel.count > 0
        width: implicitWidth
        implicitWidth: Math.round(bar.iconSize * 0.75) + 2 * Tokens.itemPadding
        iconSize: bar.iconSize
        expanded: bar.expanded
        onToggled: bar.expanded = !bar.expanded
    }

    BarList {
        id: visibleList
        anchors.left: chevron.right
        anchors.leftMargin: bar.cfg.itemSpacing
        width: contentWidth
        height: parent.height
        model: visibleModel
    }

    // Native items, left to right like macOS: Now Playing, Bluetooth, Sound, Battery, Wi-Fi
    // (Wi-Fi sits last, next to Control Center).
    component Extra: ExtraButton {
        id: extra
        height: extrasRow.height
        iconSize: bar.iconSize
        menuOpen: menuPopup.visible && menuPopup.button === extra
        anyMenuOpen: bar.menuOpen
        onOpenRequested: bar.openExtra(extra)
    }

    Row {
        id: extrasRow
        anchors.left: visibleList.right
        anchors.leftMargin: bar.cfg.itemSpacing
        height: parent.height
        spacing: bar.cfg.itemSpacing

        Extra {
            readonly property var media: backends.media
            visible: !!media && media.hasPlayer
            backend: media
            iconName: media && media.playing ? "media-playback-playing-symbolic" : "media-playback-paused-symbolic"
            toolTip: media ? media.title : ""
            toolTipSub: media ? media.artist : ""
            dropdown: Component { MediaDropdown {} }
            onMiddleClicked: media.playPause()
        }

        Extra {
            readonly property var bt: backends.bluetooth
            visible: !!bt && bt.available
            backend: bt
            iconName: bar.glyph("bluetooth")
            iconOpacity: bt && bt.enabled ? 1 : 0.4
            toolTip: i18n("Bluetooth")
            toolTipSub: !bt ? "" : !bt.enabled ? i18n("Off") : bt.connectedDevice || i18n("No devices connected")
            dropdown: Component { BluetoothDropdown {} }
        }

        Extra {
            readonly property var snd: backends.sound
            visible: !!snd
            backend: snd
            iconName: !snd ? "" : bar.glyph(snd.muted || snd.volume <= 0 ? "volume-muted"
                                           : snd.volume < 34 ? "volume-1" : snd.volume < 67 ? "volume-2" : "volume-3")
            toolTip: i18n("Sound")
            toolTipSub: !snd ? "" : snd.muted ? i18n("Muted") : i18n("%1% — %2", snd.volume, snd.deviceName)
            dropdown: Component { SoundDropdown {} }
            onMiddleClicked: snd.toggleMute()
            onWheelMoved: delta => snd.setVolume(snd.volume + (delta > 0 ? 5 : -5))
        }

        Extra {
            readonly property var bat: backends.battery
            visible: !!bat && bat.available
            backend: bat
            glyph: Component {
                BatteryGlyph {
                    size: bar.iconSize
                    percent: backends.battery ? backends.battery.percent : 0
                    pluggedIn: backends.battery ? backends.battery.pluggedIn : false
                }
            }
            label: bat && bar.cfg.batteryPercent ? bat.percent + "%" : ""
            toolTip: bat ? i18n("Battery %1%", bat.percent) : ""
            toolTipSub: bat ? bat.timeText : ""
            dropdown: Component { BatteryDropdown {} }
        }
        Extra {
            readonly property var net: backends.network
            visible: !!net
            backend: net
            iconName: !net ? "" : net.glyph ? bar.glyph(net.glyph) : net.iconName
            toolTip: i18n("Wi-Fi")
            toolTipSub: !net ? "" : !net.enabled ? i18n("Off") : net.connected ? net.ssid : i18n("Not connected")
            dropdown: Component { WifiDropdown {} }
        }

    }
}

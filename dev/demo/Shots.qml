import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "../../package/contents/ui"
import "../../package/contents/ui/extras"
import "../../package/contents/ui/menu"
import "../../package/contents/ui/theme"

// README screenshots with made-up data (no personal apps, networks, devices or media).
// Loaded by scripts/screenshot.sh inside plasmawindowed; saves PNGs to `outDir`, then quits.
Item {
    id: root

    property string outDir
    readonly property int iconSize: 20
    width: 1400
    height: 900

    // ---------- mock backends (same interface as package/contents/ui/backends) ----------
    QtObject {
        id: battery
        readonly property bool available: true
        readonly property int percent: 82
        readonly property bool pluggedIn: false
        readonly property bool charging: false
        readonly property bool full: false
        readonly property string timeText: i18n("%1 remaining", "4:12")
        readonly property bool hasProfiles: true
        readonly property var profiles: ["power-saver", "balanced", "performance"]
        readonly property string activeProfile: "balanced"
        function setProfile(n) {}
        function profileLabel(n) {
            return { "power-saver": i18n("Low Power"), "balanced": i18n("Balanced"), "performance": i18n("High Performance") }[n];
        }
        function openSettings() {}
    }

    QtObject {
        id: network
        readonly property bool available: true
        readonly property bool enabled: true
        readonly property bool connected: true
        readonly property string ssid: "Home"
        readonly property var networks: ListModel {
            ListElement { Name: "Home"; Signal: 90; SecurityType: 3; ItemUniqueName: "home"; Uuid: "x" }
            ListElement { Name: "Office"; Signal: 70; SecurityType: 3; ItemUniqueName: "office"; Uuid: "" }
            ListElement { Name: "Café Guest"; Signal: 45; SecurityType: 0; ItemUniqueName: "cafe"; Uuid: "" }
            ListElement { Name: "Neighbour 5G"; Signal: 20; SecurityType: 3; ItemUniqueName: "n5g"; Uuid: "" }
        }
        function scan() {}
        function isActive(item) { return item.Name === "Home"; }
        function isActivating(item) { return false; }
        function needsPassword(item) { return !item.Uuid && item.SecurityType !== 0; }
        function minPasswordLength(item) { return 8; }
        function activate(item, pw) {}
        function disconnect(item) {}
        function toggle() {}
        function openSettings() {}
    }

    QtObject {
        id: sound
        readonly property bool available: true
        readonly property real volume: 62
        readonly property bool muted: false
        readonly property string iconName: "audio-volume-medium-symbolic"
        readonly property var outputs: ListModel {
            ListElement { Description: "Built-in Speakers"; Default: true }
            ListElement { Description: "Headphones"; Default: false }
        }
        readonly property bool inputAvailable: true
        readonly property real inputVolume: 70
        readonly property bool inputMuted: false
        readonly property string inputIconName: "microphone-sensitivity-high-symbolic"
        readonly property var inputs: ListModel {
            ListElement { Description: "Built-in Microphone"; Default: true }
            ListElement { Description: "Headset Microphone"; Default: false }
        }
        function setVolume(v) {}
        function setDefaultOutput(o) {}
        function setInputVolume(v) {}
        function toggleInputMute() {}
        function setDefaultInput(s) {}
        function openSettings() {}
    }

    QtObject {
        id: bluetooth
        readonly property bool available: true
        readonly property bool enabled: true
        readonly property var devices: ListModel {
            ListElement { Name: "Wireless Headphones"; Ubi: "1"; Icon: "audio-headphones"; Paired: true; Connected: true; Connecting: false; Disconnecting: false }
            ListElement { Name: "Keyboard"; Ubi: "2"; Icon: "input-keyboard"; Paired: true; Connected: false; Connecting: false; Disconnecting: false }
            ListElement { Name: "Mouse"; Ubi: "3"; Icon: "input-mouse"; Paired: true; Connected: false; Connecting: false; Disconnecting: false }
        }
        function toggle() {}
        function toggleDevice(u) {}
        function pairNewDevice() {}
        function openSettings() {}
    }

    QtObject {
        id: media
        readonly property bool hasPlayer: true
        readonly property bool playing: true
        readonly property string title: "Morning Light"
        readonly property string artist: "Demo Artist"
        readonly property string artUrl: ""
        readonly property string appIcon: "audio-x-generic"
        readonly property string identity: "Music Player"
        readonly property bool canGoNext: true
        readonly property bool canGoPrevious: true
        readonly property bool canRaise: true
        function playPause() {}
        function next() {}
        function previous() {}
        function raise() {}
    }

    // ---------- the bar ----------
    component DemoApp: Item {
        property string icon
        property bool dot: false
        width: root.iconSize + 2 * Tokens.itemPadding
        height: 30
        Kirigami.Icon {
            anchors.centerIn: parent
            width: root.iconSize
            height: width
            roundToIconSize: false
            source: parent.icon
            isMask: true
            color: Tokens.iconColor
        }
        Rectangle {
            visible: parent.dot
            width: 6; height: 6; radius: 3
            x: parent.width / 2 + root.iconSize / 2 - 4
            y: 15 - root.iconSize / 2 - 2
            color: Tokens.accent
        }
    }

    Rectangle {
        id: barShot
        width: barRow.implicitWidth + 24
        height: 30
        color: Kirigami.Theme.backgroundColor

        Row {
            id: barRow
            x: 12
            height: 30
            spacing: 2

            OverflowChevron {
                height: 30
                width: Math.round(root.iconSize * 0.75) + 2 * Tokens.itemPadding
                iconSize: root.iconSize
                hasHidden: true
            }
            DemoApp { icon: "mail-message-new-symbolic"; dot: true }
            DemoApp { icon: "folder-cloud-symbolic" }
            DemoApp { icon: "smartphone-symbolic" }
            DemoApp { icon: "media-record-symbolic" }
            ExtraButton {
                height: 30; iconSize: root.iconSize
                iconName: Qt.resolvedUrl("../../package/contents/icons/sb-bluetooth.svg")
            }
            ExtraButton {
                height: 30; iconSize: root.iconSize
                iconName: Qt.resolvedUrl("../../package/contents/icons/sb-volume-2.svg")
            }
            ExtraButton {
                height: 30; iconSize: root.iconSize
                label: "82%"
                glyph: Component { BatteryGlyph { size: root.iconSize; percent: 82 } }
            }
            ExtraButton {
                height: 30; iconSize: root.iconSize
                menuOpen: true
                iconName: Qt.resolvedUrl("../../package/contents/icons/sb-wifi-3.svg")
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                leftPadding: 10
                text: "Tue 1 Dec  10:03"
                color: Tokens.textColor
                font: Kirigami.Theme.defaultFont
            }
        }
    }

    // ---------- dropdowns + an app menu ----------
    component Frame: Rectangle {
        default property alias content: holder.data
        color: Kirigami.Theme.backgroundColor
        radius: 12
        border.width: 1
        border.color: Tokens.separator
        width: holder.childrenRect.width
        height: holder.childrenRect.height
        Item { id: holder; anchors.fill: parent }
    }

    ListModel {
        id: appMenu
        ListElement { itemId: 1; label: "Open Mail"; enabled: true; isSeparator: false; hasIcon: false; icon: ""; toggleType: ""; checked: false; hasSubmenu: false; shortcut: "" }
        ListElement { itemId: 2; label: "Check for New Mail"; enabled: true; isSeparator: false; hasIcon: false; icon: ""; toggleType: ""; checked: false; hasSubmenu: false; shortcut: "Ctrl+Shift+N" }
        ListElement { itemId: 3; label: ""; enabled: true; isSeparator: true; hasIcon: false; icon: ""; toggleType: ""; checked: false; hasSubmenu: false; shortcut: "" }
        ListElement { itemId: 4; label: "Notifications"; enabled: true; isSeparator: false; hasIcon: false; icon: ""; toggleType: "checkmark"; checked: true; hasSubmenu: false; shortcut: "" }
        ListElement { itemId: 5; label: "Do Not Disturb"; enabled: true; isSeparator: false; hasIcon: false; icon: ""; toggleType: "checkmark"; checked: false; hasSubmenu: false; shortcut: "" }
        ListElement { itemId: 6; label: "Accounts"; enabled: true; isSeparator: false; hasIcon: false; icon: ""; toggleType: ""; checked: false; hasSubmenu: true; shortcut: "" }
        ListElement { itemId: 7; label: ""; enabled: true; isSeparator: true; hasIcon: false; icon: ""; toggleType: ""; checked: false; hasSubmenu: false; shortcut: "" }
        ListElement { itemId: 8; label: "Quit"; enabled: true; isSeparator: false; hasIcon: false; icon: ""; toggleType: ""; checked: false; hasSubmenu: false; shortcut: "Ctrl+Q" }
    }

    Row {
        id: popups
        y: 60
        spacing: 16

        Frame {
            Column {
                x: Tokens.menuPadding
                y: Tokens.menuPadding
                width: 270
                bottomPadding: Tokens.menuPadding
                Repeater {
                    model: appMenu
                    delegate: MenuRow {
                        width: 270
                        showCheckColumn: true
                        highlighted: index === 1
                    }
                }
            }
        }
        Frame { WifiDropdown { backend: network } }
        Frame { BatteryDropdown { backend: battery } }
        Frame { SoundDropdown { backend: sound } }
        Frame { BluetoothDropdown { backend: bluetooth } }
        Frame { MediaDropdown { backend: media } }
    }

    function save(item, name, scale) {
        item.grabToImage(r => r.saveToFile(outDir + "/" + name + ".png"),
                         Qt.size(item.width * scale, item.height * scale));
    }

    Timer {
        interval: 1200
        running: true
        onTriggered: {
            root.save(barShot, "bar", 3);
            root.save(popups, "dropdowns", 2);
            quitTimer.start();
        }
    }
    Timer { id: quitTimer; interval: 800; onTriggered: Qt.quit() }
}

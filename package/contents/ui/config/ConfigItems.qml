import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.itsmefdil.statusbar

// Every app seen so far: Show / Hidden / Never, keep colors, and order (↑/↓).
ConfigBase {
    id: page

    property var rows: []            // [{ key, title }] in bar order
    property var liveTitles: ({})    // key -> title, apps running right now
    property var liveIcons: ({})     // key -> icon source

    // A private host just to show live icons and titles on this page.
    SniItemsModel { id: live }
    Instantiator {
        model: live
        delegate: QtObject {
            required property string itemKey
            required property string title
            required property var icon
            required property var iconMask
            required property var iconAccent
            required property bool iconIsMonochrome
            required property bool iconIsSymbolic
            // Same look as in the bar (auto mode): grayscale and template icons follow the theme.
            Component.onCompleted: page.setLive(itemKey, true, title || page.knownMap().get(itemKey) || itemKey,
                { source: iconMask ? iconMask : icon, mask: !!iconMask || (iconIsMonochrome && !iconIsSymbolic),
                  accent: iconMask ? iconAccent : undefined })
            Component.onDestruction: page.setLive(itemKey, false)
        }
    }

    Component.onCompleted: buildRows()

    function setLive(key, running, title, icon) {
        const titles = Object.assign({}, liveTitles);
        const icons = Object.assign({}, liveIcons);
        if (running) {
            titles[key] = title;
            icons[key] = icon;
        } else {
            delete titles[key];
            delete icons[key];
        }
        liveTitles = titles;
        liveIcons = icons;
        buildRows();
    }

    function knownMap() {
        const known = new Map();
        for (const entry of cfg_knownItems) {
            const tab = entry.indexOf("\t");
            const key = tab < 0 ? entry : entry.slice(0, tab);
            known.set(key, tab < 0 ? key : entry.slice(tab + 1));
        }
        for (const key in liveTitles)
            known.set(key, liveTitles[key]);
        return known;
    }

    // Saved order first; everything else after it, by title.
    function buildRows() {
        const known = knownMap();
        const ordered = cfg_itemOrder.filter(k => known.has(k));
        const rest = [...known.keys()].filter(k => !ordered.includes(k))
            .sort((a, b) => known.get(a).localeCompare(known.get(b)));
        rows = ordered.concat(rest).map(k => ({ key: k, title: known.get(k) }));
    }

    function without(list, key) {
        return list.filter(k => k !== key);
    }

    function stateOf(key) {
        return cfg_neverItems.includes(key) ? 2 : cfg_hiddenItems.includes(key) ? 1 : 0;
    }

    function setState(key, state) {
        cfg_hiddenItems = without(cfg_hiddenItems, key).concat(state === 1 ? [key] : []);
        cfg_neverItems = without(cfg_neverItems, key).concat(state === 2 ? [key] : []);
    }

    function setKeepColors(key, keep) {
        cfg_keepColorItems = without(cfg_keepColorItems, key).concat(keep ? [key] : []);
    }

    function move(index, step) {
        const target = index + step;
        if (target < 0 || target >= rows.length)
            return;
        const next = rows.slice();
        [next[index], next[target]] = [next[target], next[index]];
        rows = next;
        cfg_itemOrder = next.map(r => r.key);
    }

    function forget(key) {
        cfg_knownItems = cfg_knownItems.filter(e => e !== key && !e.startsWith(key + "\t"));
        cfg_itemOrder = without(cfg_itemOrder, key);
        cfg_hiddenItems = without(cfg_hiddenItems, key);
        cfg_neverItems = without(cfg_neverItems, key);
        cfg_keepColorItems = without(cfg_keepColorItems, key);
        buildRows();
    }

    function setExtra(name, on) {
        cfg_extras = without(cfg_extras, name).concat(on ? [name] : []);
    }

    ColumnLayout {
        spacing: Kirigami.Units.smallSpacing

        Kirigami.Heading {
            level: 4
            text: i18n("System items")
        }
        GridLayout {
            columns: 2
            columnSpacing: Kirigami.Units.largeSpacing
            Repeater {
                model: [
                    { key: "battery", label: i18n("Battery") },
                    { key: "network", label: i18n("Wi-Fi / Network") },
                    { key: "sound", label: i18n("Sound") },
                    { key: "bluetooth", label: i18n("Bluetooth") },
                    { key: "media", label: i18n("Now Playing (while media plays)") },
                ]
                delegate: QQC2.CheckBox {
                    required property var modelData
                    text: modelData.label
                    checked: page.cfg_extras.includes(modelData.key)
                    onToggled: page.setExtra(modelData.key, checked)
                }
            }
            QQC2.CheckBox {
                text: i18n("Show battery percentage")
                enabled: page.cfg_extras.includes("battery")
                checked: page.cfg_batteryPercent
                onToggled: page.cfg_batteryPercent = checked
            }
        }

        Kirigami.Separator {
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.smallSpacing
            Layout.bottomMargin: Kirigami.Units.smallSpacing
        }

        Kirigami.Heading {
            level: 4
            text: i18n("App icons")
        }

        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: i18n("Hidden icons sit behind the ‹ button in the bar. Apps that are idle (Passive) are hidden automatically.")
        }

        Kirigami.PlaceholderMessage {
            visible: page.rows.length === 0
            Layout.fillWidth: true
            text: i18n("No apps with tray icons yet")
        }

        Repeater {
            model: page.rows
            delegate: QQC2.ItemDelegate {
                id: row
                required property var modelData
                required property int index
                readonly property bool running: page.liveTitles[modelData.key] !== undefined

                Layout.fillWidth: true
                hoverEnabled: true
                down: false

                contentItem: RowLayout {
                    spacing: Kirigami.Units.smallSpacing

                    Kirigami.Icon {
                        readonly property var live: row.running ? page.liveIcons[row.modelData.key] : null
                        Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                        Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                        source: live ? live.source : "application-x-executable-symbolic"
                        isMask: live ? live.mask : false
                        color: Kirigami.Theme.textColor
                        opacity: row.running ? 1 : 0.5

                        Kirigami.Icon {
                            anchors.fill: parent
                            visible: !!parent.live && parent.live.accent !== undefined
                            source: visible ? parent.live.accent : ""
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        QQC2.Label {
                            Layout.fillWidth: true
                            text: row.modelData.title
                            elide: Text.ElideRight
                        }
                        QQC2.Label {
                            visible: !row.running
                            text: i18n("Not running")
                            font: Kirigami.Theme.smallFont
                            color: Kirigami.Theme.disabledTextColor
                        }
                    }

                    QQC2.ComboBox {
                        model: [i18n("Show"), i18n("Hidden"), i18n("Never")]
                        currentIndex: page.stateOf(row.modelData.key)
                        onActivated: index => page.setState(row.modelData.key, index)
                        Accessible.name: i18n("Visibility of %1", row.modelData.title)
                    }

                    QQC2.CheckBox {
                        text: i18n("Keep colors")
                        checked: page.cfg_keepColorItems.includes(row.modelData.key)
                        onToggled: page.setKeepColors(row.modelData.key, checked)
                    }

                    QQC2.ToolButton {
                        icon.name: "go-up-symbolic"
                        enabled: row.index > 0
                        onClicked: page.move(row.index, -1)
                        QQC2.ToolTip.text: i18n("Move left in the bar")
                        QQC2.ToolTip.visible: hovered
                        Accessible.name: QQC2.ToolTip.text
                    }
                    QQC2.ToolButton {
                        icon.name: "go-down-symbolic"
                        enabled: row.index < page.rows.length - 1
                        onClicked: page.move(row.index, 1)
                        QQC2.ToolTip.text: i18n("Move right in the bar")
                        QQC2.ToolTip.visible: hovered
                        Accessible.name: QQC2.ToolTip.text
                    }
                    QQC2.ToolButton {
                        icon.name: "edit-delete-remove-symbolic"
                        opacity: row.running ? 0 : 1
                        enabled: !row.running
                        onClicked: page.forget(row.modelData.key)
                        QQC2.ToolTip.text: i18n("Forget this app")
                        QQC2.ToolTip.visible: hovered
                        Accessible.name: QQC2.ToolTip.text
                    }
                }
            }
        }
    }
}

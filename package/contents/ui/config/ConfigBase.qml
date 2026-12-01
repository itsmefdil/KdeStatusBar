import QtQuick
import org.kde.kcmutils as KCM

// Plasma hands every config key (and its default) to every config page; declaring them all
// here keeps the pages free of "property not found" warnings.
KCM.SimpleKCM {
    property var cfg_itemOrder: []
    property var cfg_itemOrderDefault: []
    property var cfg_hiddenItems: []
    property var cfg_hiddenItemsDefault: []
    property var cfg_neverItems: []
    property var cfg_neverItemsDefault: []
    property var cfg_keepColorItems: []
    property var cfg_keepColorItemsDefault: []
    property var cfg_knownItems: []
    property var cfg_knownItemsDefault: []
    property var cfg_extras: []
    property var cfg_extrasDefault: []
    property bool cfg_batteryPercent
    property bool cfg_batteryPercentDefault
    property string cfg_monochromeMode
    property string cfg_monochromeModeDefault
    property int cfg_iconSize
    property int cfg_iconSizeDefault
    property int cfg_itemSpacing
    property int cfg_itemSpacingDefault
    property int cfg_autoCollapse
    property int cfg_autoCollapseDefault
}

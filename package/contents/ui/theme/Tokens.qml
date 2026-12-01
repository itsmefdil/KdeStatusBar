pragma Singleton
import QtQuick
import org.kde.kirigami as Kirigami

// Every size, color and duration (docs/DESIGN.md §5–6). Components use no magic numbers.
QtObject {
    // Bar
    readonly property int iconSize: 16
    readonly property int itemPadding: 6
    readonly property int itemSpacing: 2
    readonly property int highlightRadius: 6
    readonly property int highlightInset: 0     // full bar height, like the macOS menu bar

    // Menus
    readonly property int menuPadding: 5
    readonly property int menuRowHeight: 24
    readonly property int menuSeparatorHeight: 9
    readonly property int menuRowRadius: 6
    readonly property int menuRowPadding: 8          // inside a row, left and right
    readonly property int menuColumn: 18             // check / icon column width
    readonly property int menuShortcutGap: 24
    readonly property int menuMinWidth: 200
    readonly property int menuMaxWidth: 360
    readonly property int menuMaxHeight: 560

    // Dropdowns of the native extras (battery, Wi-Fi, sound …)
    readonly property int dropdownWidth: 300
    readonly property int dropdownPadding: 6
    readonly property int dropdownRowHeight: 28        // rows with a round icon badge
    readonly property int dropdownBadge: 24            // round icon badge (network, device)
    readonly property int sliderTrack: 22

    // Colors (follow the Plasma color scheme)
    readonly property bool dark: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Dark
    readonly property color iconColor: Kirigami.Theme.textColor
    readonly property color highlight: dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.10)
    readonly property color highlightOpen: dark ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(0, 0, 0, 0.14)
    readonly property color menuRowHover: Kirigami.Theme.highlightColor
    readonly property color menuRowHoverText: Kirigami.Theme.highlightedTextColor
    readonly property color separator: dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.10)
    readonly property color textColor: Kirigami.Theme.textColor
    readonly property color accent: Kirigami.Theme.highlightColor
    readonly property color badgeOff: dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.08)
    readonly property color sliderTrackColor: dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.08)
    readonly property color sliderFill: dark ? Qt.rgba(1, 1, 1, 0.92) : "#ffffff"
    readonly property color sliderIconOnFill: Qt.rgba(0, 0, 0, 0.6)
    readonly property color knobBorder: Qt.rgba(0, 0, 0, 0.12)
    readonly property color textSecondary: Qt.rgba(textColor.r, textColor.g, textColor.b, dark ? 0.55 : 0.50)

    // Motion; 0 when the user turned animations off.
    readonly property bool animate: Kirigami.Units.longDuration > 0
    readonly property int fast: animate ? 100 : 0
    readonly property int normal: animate ? 180 : 0
    readonly property int slide: animate ? 220 : 0
    readonly property int page: animate ? 260 : 0
}

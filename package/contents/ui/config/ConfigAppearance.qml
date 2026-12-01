import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

ConfigBase {
    id: page

    Kirigami.FormLayout {
        QQC2.SpinBox {
            Kirigami.FormData.label: i18n("Icon size:")
            // 0 = automatic; the spin box jumps from "Automatic" straight to 14 px.
            from: 13
            to: 28
            value: page.cfg_iconSize === 0 ? 13 : page.cfg_iconSize
            onValueModified: page.cfg_iconSize = value <= 13 ? 0 : value
            textFromValue: v => v <= 13 ? i18n("Automatic") : i18n("%1 px", v)
            valueFromText: t => parseInt(t) || 13
        }

        QQC2.SpinBox {
            Kirigami.FormData.label: i18n("Space between icons:")
            from: 0
            to: 8
            value: page.cfg_itemSpacing
            onValueModified: page.cfg_itemSpacing = value
            textFromValue: v => i18n("%1 px", v)
        }

        QQC2.ComboBox {
            id: mono
            Kirigami.FormData.label: i18n("App icon colors:")
            readonly property var modes: ["auto", "all", "none"]
            model: [i18n("Automatic (macOS style)"), i18n("Monochrome for all"), i18n("Original colors")]
            currentIndex: Math.max(0, modes.indexOf(page.cfg_monochromeMode))
            onActivated: index => page.cfg_monochromeMode = modes[index]
        }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
            color: Kirigami.Theme.disabledTextColor
            text: [
                i18n("Gray icons follow the panel color; colorful icons keep their colors. Status dots stay colored."),
                i18n("Every icon is drawn in the panel color. Colorful badges may become solid shapes."),
                i18n("Icons are shown exactly as the apps provide them.")
            ][mono.currentIndex]
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.SpinBox {
            Kirigami.FormData.label: i18n("Collapse hidden icons after:")
            from: 0
            to: 60
            value: page.cfg_autoCollapse
            onValueModified: page.cfg_autoCollapse = value
            textFromValue: v => v === 0 ? i18n("Never") : i18np("%1 second", "%1 seconds", v)
            valueFromText: t => parseInt(t) || 0
        }
    }
}

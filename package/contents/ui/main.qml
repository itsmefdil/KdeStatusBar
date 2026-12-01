import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

// The whole widget lives in the panel: the bar *is* the representation and there is
// no Plasma popup. Item menus get their own popups (M1).
PlasmoidItem {
    id: root

    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    // plasmawindowed and the desktop always show the full representation; use the bar there too.
    compactRepresentation: barComponent
    fullRepresentation: barComponent

    Component {
        id: barComponent

        Item {
            id: holder
            readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
            readonly property bool missingModule: loader.status === Loader.Error

            implicitWidth: missingModule ? Kirigami.Units.iconSizes.small : loader.implicitWidth
            implicitHeight: Kirigami.Units.iconSizes.small

            Layout.minimumWidth: vertical ? -1 : implicitWidth
            Layout.preferredWidth: Layout.minimumWidth
            Layout.maximumWidth: Layout.minimumWidth
            Layout.fillHeight: !vertical

            // StatusBar.qml imports the C++ module. Loading it through a Loader lets us show
            // a clear message instead of an empty widget when the module is not installed.
            Loader {
                id: loader
                anchors.fill: parent
                source: "StatusBar.qml"
                onStatusChanged: if (status === Loader.Error)
                    console.warn("KdeStatusBar: C++ module io.github.itsmefdil.statusbar not found; see README")
            }

            Kirigami.Icon {
                visible: holder.missingModule
                anchors.centerIn: parent
                width: Kirigami.Units.iconSizes.small
                height: width
                source: "dialog-warning-symbolic"

                PlasmaCore.ToolTipArea {
                    anchors.fill: parent
                    mainText: i18n("Status Bar plugin not installed")
                    subText: i18n("The C++ part (io.github.itsmefdil.statusbar) could not be loaded. Run scripts/install.sh and log in again.")
                }
            }
        }
    }
}

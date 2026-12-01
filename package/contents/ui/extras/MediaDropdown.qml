import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "../controls"
import "../theme"

DropdownPage {
    id: page
    required property var backend

    DropdownHeader { title: i18n("Now Playing") }

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: Tokens.menuRowPadding
        Layout.rightMargin: Tokens.menuRowPadding
        Layout.topMargin: 2
        Layout.bottomMargin: 4
        spacing: 10

        Kirigami.ShadowedImage {
            Layout.preferredWidth: 48
            Layout.preferredHeight: 48
            radius: 6
            source: page.backend.artUrl
            fillMode: Image.PreserveAspectCrop
            color: Tokens.badgeOff
            Kirigami.Icon {
                visible: page.backend.artUrl === ""
                anchors.centerIn: parent
                width: 24
                height: 24
                source: page.backend.appIcon || "audio-x-generic-symbolic"
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text {
                Layout.fillWidth: true
                text: page.backend.title
                color: Tokens.textColor
                font.family: Kirigami.Theme.defaultFont.family
                font.pointSize: Kirigami.Theme.defaultFont.pointSize
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: page.backend.artist
                color: Tokens.textSecondary
                font: Kirigami.Theme.defaultFont
                elide: Text.ElideRight
            }
        }
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        Layout.bottomMargin: 4
        spacing: 18
        Repeater {
            model: [
                { icon: "media-skip-backward-symbolic", name: i18n("Previous"), ok: page.backend.canGoPrevious, act: () => page.backend.previous() },
                { icon: page.backend.playing ? "media-playback-pause-symbolic" : "media-playback-start-symbolic",
                  name: page.backend.playing ? i18n("Pause") : i18n("Play"), ok: page.backend.hasPlayer, act: () => page.backend.playPause() },
                { icon: "media-skip-forward-symbolic", name: i18n("Next"), ok: page.backend.canGoNext, act: () => page.backend.next() },
            ]
            delegate: MouseArea {
                required property var modelData
                implicitWidth: 32
                implicitHeight: 32
                hoverEnabled: true
                enabled: modelData.ok
                opacity: enabled ? 1 : 0.35
                onClicked: modelData.act()
                Accessible.role: Accessible.Button
                Accessible.name: modelData.name
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Tokens.highlight
                    visible: parent.containsMouse
                }
                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    source: parent.modelData.icon
                    isMask: true
                    color: Tokens.textColor
                }
            }
        }
    }

    DropdownSeparator { visible: page.backend.canRaise }
    ActionRow {
        visible: page.backend.canRaise
        text: i18n("Open %1", page.backend.identity)
        onTriggered: page.closeAnd(page.backend.raise)
    }
}

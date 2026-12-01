import QtQuick
import org.kde.kirigami as Kirigami
import "../theme"

// macOS battery: rounded outline + nub, filled to the charge level; red when low on battery,
// a bolt while plugged in. Sized from the bar's icon size.
Item {
    id: glyph

    property int size: Tokens.iconSize
    property int percent: 100
    property bool pluggedIn: false

    // At 20 px icons: a 29 × 14 px body, as wide as about one and a half icons (macOS proportion).
    readonly property int bodyWidth: Math.round(size * 1.45)
    readonly property int bodyHeight: Math.round(size * 0.7)
    readonly property real stroke: Math.max(1.2, size / 13)
    readonly property bool low: !pluggedIn && percent <= 20

    implicitWidth: bodyWidth + Math.round(stroke) + 2
    implicitHeight: bodyHeight

    Rectangle {   // outline
        id: body
        width: glyph.bodyWidth
        height: glyph.bodyHeight
        anchors.verticalCenter: parent.verticalCenter
        radius: Math.round(height * 0.3)
        color: "transparent"
        border.width: glyph.stroke
        border.color: Qt.rgba(Tokens.iconColor.r, Tokens.iconColor.g, Tokens.iconColor.b, 0.45)
    }

    Rectangle {   // nub
        anchors.left: body.right
        anchors.leftMargin: 1
        anchors.verticalCenter: body.verticalCenter
        width: Math.round(glyph.stroke) + 0.5
        height: Math.round(body.height * 0.38)
        radius: width / 2
        color: body.border.color
    }

    Rectangle {   // charge level
        readonly property real inset: glyph.stroke + 1
        x: body.x + inset
        anchors.verticalCenter: body.verticalCenter
        height: body.height - 2 * inset
        width: Math.max(height * 0.4, (body.width - 2 * inset) * Math.min(100, Math.max(0, glyph.percent)) / 100)
        radius: Math.max(1, body.radius - inset)
        color: glyph.low ? "#ff453a" : Tokens.iconColor
        Behavior on width { NumberAnimation { duration: Tokens.normal; easing.type: Easing.OutCubic } }
    }

    // Bolt cut out of the fill in the panel color while plugged in (macOS Tahoe).
    Kirigami.Icon {
        visible: glyph.pluggedIn
        anchors.centerIn: body
        width: body.height - 1
        height: width
        roundToIconSize: false
        source: Qt.resolvedUrl("../../icons/sb-bolt.svg")
        isMask: true
        color: Kirigami.Theme.backgroundColor
    }
}

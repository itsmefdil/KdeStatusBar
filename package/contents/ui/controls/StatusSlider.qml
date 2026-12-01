import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import "../theme"

// Capsule slider with the icon drawn inside the track (macOS style).
// Same component as KdeControlPanelTahoe's TahoeSlider, with this widget's tokens.
// - While dragging the fill follows the pointer 1:1.
// - Changes coming from outside (media keys, other apps) are animated.
T.Slider {
    id: control

    property string iconName
    property real wheelStep: 5
    property string accessibleName: ""
    property int trackHeight: Tokens.sliderTrack

    from: 0
    to: 100
    stepSize: 1
    live: true

    implicitWidth: 200
    implicitHeight: trackHeight
    padding: 0

    Accessible.name: accessibleName

    // Smoothed position used for drawing only.
    property real shownPosition: visualPosition
    Behavior on shownPosition {
        enabled: !control.pressed
        NumberAnimation { duration: Tokens.normal; easing.type: Easing.OutCubic }
    }

    background: Item {
        x: control.leftPadding
        y: control.topPadding + (control.availableHeight - height) / 2
        width: control.availableWidth
        height: control.trackHeight

        Rectangle {
            id: track
            anchors.fill: parent
            radius: height / 2
            color: Tokens.sliderTrackColor
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            radius: height / 2
            color: "transparent"
            border.width: 2
            border.color: Tokens.accent
            visible: control.visualFocus
        }

        Rectangle {
            id: fill
            height: parent.height
            radius: height / 2
            width: height + control.shownPosition * (parent.width - height)
            color: Tokens.sliderFill
        }

        Kirigami.Icon {
            id: icon
            x: Math.round((parent.height - width) / 2)
            anchors.verticalCenter: parent.verticalCenter
            width: Math.round(parent.height * 0.58)
            height: width
            source: control.iconName
            isMask: true
            // Icon sits on top of the fill once the fill covers it.
            color: fill.width >= icon.x + icon.width ? Tokens.sliderIconOnFill : Tokens.textColor
            z: 2
        }
    }

    handle: Rectangle {
        x: control.leftPadding + control.shownPosition * (control.availableWidth - width)
        y: control.topPadding + (control.availableHeight - height) / 2
        width: control.trackHeight
        height: width
        radius: width / 2
        color: "#ffffff"
        border.width: 1
        border.color: Tokens.knobBorder
        // Hidden at the very start so it does not cover the icon.
        opacity: control.shownPosition > 0.02 || control.pressed ? 1 : 0
        scale: control.pressed ? 1.12 : control.hovered ? 1.05 : 1
        Behavior on scale { NumberAnimation { duration: Tokens.fast; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: Tokens.fast } }
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        property int accumulated: 0
        onWheel: wheel => {
            const delta = (wheel.angleDelta.y || -wheel.angleDelta.x) * (wheel.inverted ? -1 : 1);
            accumulated += delta;
            const steps = Math.trunc(accumulated / 120);
            if (steps !== 0) {
                accumulated -= steps * 120;
                const next = Math.max(control.from, Math.min(control.to, control.value + steps * control.wheelStep));
                if (next !== control.value) {
                    control.value = next;
                    control.moved();
                }
            }
        }
    }
}

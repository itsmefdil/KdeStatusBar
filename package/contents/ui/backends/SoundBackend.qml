import QtQuick
import org.kde.kcmutils as KCMUtils
import org.kde.plasma.private.volume

// Volume backend (PipeWire/PulseAudio via plasma-pa). Shared with KdeControlPanelTahoe.
//
// Interface:
//   available, volume (0-100), muted, deviceName
//   outputs  — model, roles: PulseObject (Sink), Description, Default …
//   streams  — model, roles: PulseObject (SinkInput), Client, Name …
//   sink, toPercent(raw), setVolume(v), toggleMute(), setDefaultOutput(sink),
//   setStreamVolume(stream, v), openSettings()
QtObject {
    id: backend

    readonly property var sink: PreferredDevice.sink
    readonly property bool available: !!sink && sink.name !== "auto_null"
    readonly property real volume: available ? toPercent(sink.volume) : 0
    readonly property bool muted: available && sink.muted
    readonly property string deviceName: available ? sink.description : ""
    readonly property string iconName: !available ? "audio-volume-muted-symbolic"
        : muted || volume <= 0 ? "audio-volume-muted-symbolic"
        : volume < 34 ? "audio-volume-low-symbolic"
        : volume < 67 ? "audio-volume-medium-symbolic"
        : "audio-volume-high-symbolic"

    readonly property var outputs: PulseObjectFilterModel {
        filterOutInactiveDevices: true
        sourceModel: SinkModel {}
    }

    readonly property var streams: PulseObjectFilterModel {
        // Event sounds (notification "clicks") are a virtual stream — hide them.
        filters: [{ role: "VirtualStream", value: false }]
        sourceModel: SinkInputModel {}
    }

    function toRaw(percent) {
        return Math.round(Math.max(0, Math.min(100, percent)) / 100 * PulseAudio.NormalVolume);
    }

    function toPercent(raw) {
        return Math.round(raw / PulseAudio.NormalVolume * 100);
    }

    function setVolume(percent) {
        if (!available) {
            return;
        }
        sink.volume = toRaw(percent);
        if (percent > 0 && sink.muted) {
            sink.muted = false;
        }
    }

    function toggleMute() {
        if (available) {
            sink.muted = !sink.muted;
        }
    }

    function setDefaultOutput(pulseObject) {
        if (pulseObject) {
            pulseObject.default = true;
        }
    }

    function setStreamVolume(stream, percent) {
        if (!stream) {
            return;
        }
        stream.volume = toRaw(percent);
        if (percent > 0 && stream.muted) {
            stream.muted = false;
        }
    }

    function openSettings() {
        KCMUtils.KCMLauncher.openSystemSettings("kcm_pulseaudio");
    }
}

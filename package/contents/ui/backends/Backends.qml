import QtQuick

// Creates the backends of the enabled extras. Each backend is loaded at runtime with
// Qt.createComponent, so a missing optional package (plasma-nm, bluedevil, plasma-pa …)
// only hides that extra. A missing or disabled backend is `null`.
QtObject {
    id: backends

    property var enabledExtras: []        // e.g. ["battery", "network", "sound"]

    // Emitted before a backend is destroyed, so a dropdown showing it can be closed first.
    signal aboutToRemove(QtObject backend)

    property QtObject battery: null
    property QtObject network: null
    property QtObject sound: null
    property QtObject bluetooth: null
    property QtObject media: null

    readonly property var files: ({
        battery: "BatteryBackend.qml",
        network: "NetworkBackend.qml",
        sound: "SoundBackend.qml",
        bluetooth: "BluetoothBackend.qml",
        media: "MediaBackend.qml",
    })

    function sync() {
        for (const name in files) {
            const wanted = enabledExtras.includes(name);
            if (wanted && !backends[name]) {
                const component = Qt.createComponent(Qt.resolvedUrl(files[name]));
                if (component.status === Component.Ready)
                    backends[name] = component.createObject(backends);
                else
                    console.warn("KdeStatusBar: backend unavailable:", name, component.errorString());
            } else if (!wanted && backends[name]) {
                const old = backends[name];
                aboutToRemove(old);
                backends[name] = null;
                old.destroy();
            }
        }
    }

    onEnabledExtrasChanged: sync()
    Component.onCompleted: sync()
}

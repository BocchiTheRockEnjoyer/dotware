import QtQuick
import org.kde.plasma.workspace.dbus as DBus

// Whether the screen is locked: a video would go on playing (and making noise) behind the lock screen
Item {
    property bool locked: false
    DBus.SignalWatcher {
        busType: DBus.BusType.Session
        service: "org.freedesktop.ScreenSaver"; path: "/org/freedesktop/ScreenSaver"; iface: "org.freedesktop.ScreenSaver"
        function dbusActiveChanged(on) { locked = on === true || !!(on && on.value === true) }
    }
}

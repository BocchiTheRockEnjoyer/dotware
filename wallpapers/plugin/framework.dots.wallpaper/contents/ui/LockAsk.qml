import QtQuick
import org.kde.plasma.workspace.dbus as DBus

// Lock.qml for Plasma 6.3, which can't listen for the signal: asks every few seconds
Item {
    id: root
    property bool locked: false
    Timer {
        interval: 5000; repeat: true; running: true
        onTriggered: {
            const reply = DBus.SessionBus.asyncCall({ service: "org.freedesktop.ScreenSaver", path: "/org/freedesktop/ScreenSaver", iface: "org.freedesktop.ScreenSaver", member: "GetActive", arguments: [] })
            reply.finished.connect(() => { if (!reply.isError) { var on = reply.value; root.locked = on === true || !!(on && on.value === true) } reply.destroy() })
        }
    }
}

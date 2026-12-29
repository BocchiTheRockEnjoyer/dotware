import QtQuick
import org.kde.plasma.workspace.dbus as DBus

// Says when a swipe to another desktop begins (the Dot Swipe KWin script tells, through a shortcut's signal)
Item {
    id: root
    signal begun()
    DBus.SignalWatcher {
        busType: DBus.BusType.Session; service: "org.kde.kglobalaccel"; path: "/component/kwin"; iface: "org.kde.kglobalaccel.Component"
        function dbusglobalShortcutPressed(component, shortcut) { if (String(shortcut) === "framework_dots_swipe") root.begun() }
    }
}

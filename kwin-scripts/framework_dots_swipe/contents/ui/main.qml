import QtQuick
import org.kde.kwin

// A script can't send a signal of its own, but pressing a shortcut sends one: this shortcut does nothing and has no
// key, and the wallpaper (Covered.qml) listens for it. Sent again now and then while the swipe goes on.
Item {
    id: root
    property double told: 0
    function swiped(progress) {
        if (progress <= 0 || Date.now() - told < 700) return
        told = Date.now(); tell.call()
    }
    ShortcutHandler { name: "framework_dots_swipe"; text: "Dotware: a swipe has begun (used by the wallpaper, needs no key)"; sequence: "" }
    DBusCall {
        id: tell
        service: "org.kde.kglobalaccel"; path: "/component/kwin"; dbusInterface: "org.kde.kglobalaccel.Component"; method: "invokeShortcut"
        arguments: ["framework_dots_swipe"]
    }
    component Swipe: SwipeGestureHandler { deviceType: SwipeGestureHandler.Touchpad; onProgressChanged: root.swiped(progress) }
    Swipe { direction: SwipeGestureHandler.Left; fingerCount: 3 }
    Swipe { direction: SwipeGestureHandler.Right; fingerCount: 3 }
    Swipe { direction: SwipeGestureHandler.Up; fingerCount: 3 }
    Swipe { direction: SwipeGestureHandler.Down; fingerCount: 3 }
    Swipe { direction: SwipeGestureHandler.Left; fingerCount: 4 }
    Swipe { direction: SwipeGestureHandler.Right; fingerCount: 4 }
    Swipe { direction: SwipeGestureHandler.Up; fingerCount: 4 }
    Swipe { direction: SwipeGestureHandler.Down; fingerCount: 4 }
}

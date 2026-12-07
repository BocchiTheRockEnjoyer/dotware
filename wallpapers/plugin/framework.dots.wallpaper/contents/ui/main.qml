import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

WallpaperItem {
    id: root
    readonly property var cfg: root.configuration
    // Colours come from the colour scheme, so light/dark mode and the accent follow by themselves
    Item { id: scheme; Kirigami.Theme.inherit: false; Kirigami.Theme.colorSet: Kirigami.Theme.Window
        readonly property color accent: Kirigami.Theme.highlightColor
        readonly property color bg: Kirigami.Theme.backgroundColor }
    readonly property bool light: root.cfg.FollowMode && 0.299 * scheme.bg.r + 0.587 * scheme.bg.g + 0.114 * scheme.bg.b > 0.5
    property real mode: light ? 1 : 0
    Behavior on mode { NumberAnimation { duration: 450; easing.type: Easing.InOutSine } }
    function mix(a, b, t) { a = Qt.color(a); b = Qt.color(b); return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1) }
    accentColor: scheme.accent

    Loader {
        id: cover
        active: root.cfg.PauseCovered
        source: "Covered.qml"
        onLoaded: item.screen = Qt.binding(() => Qt.rect(Screen.virtualX, Screen.virtualY, Screen.width, Screen.height))
    }
    Loader { id: power; active: root.cfg.PauseBattery; source: "Battery.qml" }
    readonly property string pattern: ["swirl", "dunes", "plate"].indexOf(root.cfg.Pattern) >= 0 ? root.cfg.Pattern : "blackhole"
    Loader { id: music; active: root.pattern === "dunes"; source: "Music.qml" }
    // The pointer. The desktop's icon layer sits above the wallpaper and keeps hover to itself, so this listens on the
    // desktop window's root instead, which sees the pointer everywhere on the desktop without taking anything from it.
    HoverHandler { id: hover; parent: root.Window.contentItem; enabled: root.cfg.ReactPointer && root.visible; blocking: false }
    readonly property point pointer: hover.hovered && hover.parent ? root.mapFromItem(hover.parent, hover.point.position.x, hover.point.position.y) : Qt.point(-1e5, -1e5)
    // Day of the year, for the plate: checked every 10 minutes
    property int day: 1
    function today() { var n = new Date(); root.day = Math.floor((n - new Date(n.getFullYear(), 0, 0)) / 86400000) }
    Timer { interval: 600000; repeat: true; running: root.pattern === "plate"; triggeredOnStart: true; onTriggered: root.today() }

    Dots {
        anchors.fill: parent
        running: root.visible && !(cover.item && cover.item.covered) && !(power.item && power.item.onBattery)
        fps: Math.max(10, Math.min(60, root.cfg.Fps))
        speed: root.cfg.Speed / 100
        gain: 2.6 * root.cfg.Brightness / 100
        accent: scheme.accent
        hotColor: root.mix(root.mix(scheme.accent, "white", 0.38), root.mix(scheme.accent, "black", 0.3), root.mode)
        background: root.mix("#090909", "#ededed", root.mode)
        lightness: root.mode
        pattern: root.pattern
        music: !!(music.item && music.item.playing)
        pointerPx: root.pointer
        day: root.day
    }
}

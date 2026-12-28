import QtQuick
import org.kde.taskmanager as TaskManager
import org.kde.kwindowsystem
import org.kde.plasma.workspace.dbus as DBus

// Whether this screen's desktop is hidden: by a maximised or full-screen window, or by windows side by side
Item {
    id: cv
    property rect screen
    readonly property bool covered: _covered && !KWindowSystem.showingDesktop && !passing
    property bool _covered: false
    // how much of the desktop shows through the windows, 0..1
    readonly property real seen: KWindowSystem.showingDesktop ? 1 : _seen
    property real _seen: 1

    TaskManager.ActivityInfo { id: activityInfo }
    TaskManager.VirtualDesktopInfo { id: desktopInfo; onCurrentDesktopChanged: { cv.pass(); later.restart() } }
    // On the way to another desktop it plays at once, rather than when the swipe is over and the windows there have been
    // looked at. The Dot Swipe KWin script says when a swipe begins, through a shortcut's signal.
    property bool passing: false
    function pass() { passing = true; passed.restart() }
    Timer { id: passed; interval: 1500; onTriggered: cv.passing = false }
    DBus.SignalWatcher {
        busType: DBus.BusType.Session; service: "org.kde.kglobalaccel"; path: "/component/kwin"; iface: "org.kde.kglobalaccel.Component"
        function dbusglobalShortcutPressed(component, shortcut) { if (String(shortcut) === "framework_dots_swipe") cv.pass() }
    }
    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupDisabled
        filterByVirtualDesktop: true
        virtualDesktop: desktopInfo.currentDesktop
        filterByActivity: true
        activity: activityInfo.currentActivity
        filterByScreen: true
        screenGeometry: cv.screen
        filterMinimized: true
        onDataChanged: later.restart()
        onCountChanged: later.restart()
    }
    // Windows move in many small steps: look again once they've settled
    Timer { id: later; interval: 300; onTriggered: cv.check() }
    onScreenChanged: later.restart()
    Component.onCompleted: later.restart()

    function role(i, name) { return tasks.data(tasks.makeModelIndex(i), TaskManager.AbstractTasksModel[name]) }
    function check() {
        var s = cv.screen, rects = []
        if (s.width <= 0) { _covered = false; _seen = 1; return }
        for (var i = 0; i < tasks.count; i++) {
            if (role(i, "IsWindow") !== true || role(i, "IsMinimized") === true) continue
            if (role(i, "IsFullScreen") === true || role(i, "IsMaximized") === true) { _covered = true; _seen = 0; return }
            var g = role(i, "Geometry")
            if (g && g.width > 0) rects.push(g)
        }
        // Side by side: check a grid of points, and count the desktop as hidden when almost none show through.
        // Only inside the area the windows span: the strips under the top bar and the dock never get covered, and
        // counting them kept it running behind two windows side by side.
        function share(bx, by, bw, bh) {
            var seen = 0, total = 0
            for (var y = 0; y < 12; y++) for (var x = 0; x < 16; x++) {
                var px = bx + (x + 0.5) * bw / 16, py = by + (y + 0.5) * bh / 12, hit = false
                for (var k = 0; k < rects.length && !hit; k++) { var r = rects[k]; hit = px >= r.x && px < r.x + r.width && py >= r.y && py < r.y + r.height }
                total++; if (!hit) seen++
            }
            return seen / total
        }
        var x0 = s.x + s.width, y0 = s.y + s.height, x1 = s.x, y1 = s.y
        for (var q = 0; q < rects.length; q++) {
            var g2 = rects[q]
            x0 = Math.min(x0, Math.max(s.x, g2.x)); y0 = Math.min(y0, Math.max(s.y, g2.y))
            x1 = Math.max(x1, Math.min(s.x + s.width, g2.x + g2.width)); y1 = Math.max(y1, Math.min(s.y + s.height, g2.y + g2.height))
        }
        var spans = x1 - x0 >= s.width * 0.95 && y1 - y0 >= s.height * 0.85      // the windows reach (almost) edge to edge
        _covered = spans && share(x0, y0, x1 - x0, y1 - y0) < 0.08
        _seen = share(s.x, s.y, s.width, s.height)
    }
}

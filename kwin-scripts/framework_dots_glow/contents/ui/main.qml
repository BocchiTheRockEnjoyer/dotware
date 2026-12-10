import QtQuick
import QtQuick.Window as QW
import org.kde.kwin
import org.kde.kirigami as Kirigami

// Dot Glow: a narrow dithered band of dots hugging the window you're using, drawn above every other window. When focus
// moves, it lifts off as a swarm of dots that flies over, like bees, and settles round the next window. It's one see-through layer over the screen that only redraws a few times a
// second once settled (60 while it flies), and nothing at all while a window fills the screen.
// KWin keeps its own windows above everything, so the glow leaves out the spots where a panel, the dock, a tray pop-up,
// a notification or a menu sits.
Item {
    id: root
    property var win: null
    readonly property real flight: 0.85           // seconds for the swarm to reach the next window

    function usable(w) { return !!w && w.normalWindow && !w.minimized && !w.skipTaskbar }
    // While focus moves, KWin can briefly say no window has it: wait a moment before taking the glow away, so the
    // switch still flies instead of starting over.
    Timer { id: letGo; interval: 600; onTriggered: root.win = null }
    function pick() {
        var w = Workspace.activeWindow
        if (usable(w)) { letGo.stop(); root.win = w }
        else if (w && w.desktopWindow) { letGo.stop(); root.win = null }   // desktop clicked: no glow
        else if (!w) letGo.restart()
        // pop-ups, menus and the panels keep the glow where it is
    }
    Connections { target: Workspace; function onWindowActivated() { root.pick() } }
    Connections { target: root.win; function onMinimizedChanged() { root.pick() } function onClosed() { root.win = null } }
    // While a window is dragged or resized the glow steps aside: KWin draws its own layers on the thread that moves
    // windows, and redrawing the glow on every mouse movement would make the drag jerky. It fades back in when you let go.
    readonly property bool dragging: !!win && (win.move || win.resize)
    onDraggingChanged: place()

    readonly property rect area: Workspace.virtualScreenGeometry
    readonly property rect geo: win ? win.frameGeometry : Qt.rect(0, 0, 0, 0)
    readonly property bool big: {                 // nothing to outline when it fills the screen
        if (!win || win.minimized) return true
        if (win.fullScreen) return true
        var m = Workspace.clientArea(KWin.MaximizeArea, win)
        return geo.width >= m.width - 2 && geo.height >= m.height - 2
    }
    readonly property rect rel: Qt.rect(geo.x - area.x, geo.y - area.y, geo.width, geo.height)

    // one clock, and one pair of rectangles, for every piece
    property real time: 0
    property real ripple: 0
    property real flyStart: -100
    readonly property real flyP: Math.min(1, Math.max(0, (time - flyStart) / flight))
    readonly property bool flying: flyP < 1
    property vector4d rectA: Qt.vector4d(0, 0, 0, 0)      // leaving
    property vector4d rectB: Qt.vector4d(0, 0, 0, 0)      // arriving
    property double last: 0
    Timer {
        running: root.shown
        repeat: true
        interval: root.flying || root.beesOut ? 16 : 160   // 60 frames a second while it flies, about 6 once settled
        onTriggered: { var n = Date.now(); if (root.last) { var dt = Math.min(0.3, (n - root.last) / 1000); root.time += dt; root.ripple += dt * (root.flying ? 1 : 0.35) } root.last = n; if (root.flying || root.beesOut) root.moveBees() }
        onRunningChanged: root.last = 0
    }

    // what the glow stays under: everything KWin keeps above ordinary windows (up to 8 of them)
    property var covers: []
    function coverAt(i) { var c = covers[i]; return c ? Qt.vector4d(c.x, c.y, c.width, c.height) : Qt.vector4d(0, 0, 0, 0) }
    function onDesk(w) { return w.onAllDesktops || w.desktops.indexOf(Workspace.currentDesktop) >= 0 }
    function overhead(w) { return !w.deleted && w.layer >= 3 && String(w.caption).indexOf("framework-dots-glow") !== 0 && !w.minimized && !w.hidden && onDesk(w) }
    function recover() {
        var out = [], list = Workspace.stackingOrder
        for (var i = 0; i < list.length && out.length < 8; i++) {
            var w = list[i]; if (!overhead(w)) continue
            var g = w.frameGeometry; if (g.width > 0) out.push(Qt.rect(g.x - area.x, g.y - area.y, g.width, g.height))
        }
        covers = out
    }
    // many changes come in bursts: count once, a moment after the last one
    Timer { id: recoverSoon; interval: 30; onTriggered: root.recover() }
    function queueRecover() { recoverSoon.restart() }
    // a closing pop-up stays in KWin's list for its fade-out: look again once it has surely gone
    Timer { id: lateRecover; interval: 900; onTriggered: root.recover() }
    function watchCover(w) { if (!w) return
        if (w.hiddenChanged) w.hiddenChanged.connect(queueRecover)          // pop-ups can hide instead of closing
        if (w.layer >= 3) { w.frameGeometryChanged.connect(queueRecover); queueRecover() } }
    Connections {
        target: Workspace
        function onWindowAdded(w) { root.watchCover(w) }
        function onWindowRemoved() { root.queueRecover(); lateRecover.restart() }
        function onWindowActivated() { root.queueRecover() }
        function onCurrentDesktopChanged() { root.queueRecover() }
    }

    property var lastWin: null
    property bool shown: false
    function v(r) { return Qt.vector4d(r.x, r.y, r.width, r.height) }
    onRelChanged: {
        if (!win) return
        if (win !== lastWin && shown && lastWin !== null) { rectA = rectB; rectB = v(rel); flyStart = time; launch() }
        else { rectB = v(rel); if (!flying) rectA = rectB }
        lastWin = win
        place()
    }
    onBigChanged: place()
    function place() {
        var was = shown
        shown = !big && !dragging
        if (shown && !was) { fx.opacity = 0; layer.show(); fadeIn.restart() }
        else if (!shown) { fadeIn.stop(); layer.hide() }
    }
    NumberAnimation { id: fadeIn; target: fx; property: "opacity"; to: 1; duration: 180; easing.type: Easing.OutQuad }
    Component.onCompleted: { pick(); if (win) { rectB = v(rel); rectA = rectB } lastWin = win; Workspace.stackingOrder.forEach(watchCover); recover(); place() }

    // ---- the swarm ----
    // Each bee lifts off from its own spot on the old outline, a little after its neighbours, and is pulled into one
    // tight swirling ball between the two windows (each bee circling its middle at its own radius, speed and direction,
    // buzzing), which then spreads out again, every bee landing on its own spot on the new outline.
    readonly property int maxBees: 360
    property var bees: []
    property bool beesOut: false
    property point cloud: Qt.point(0, 0)
    function edgePoint(r, s, out) {                // a point s (0..1, clockwise from top-left) along r's edge, `out` px outside
        var w = r.z, h = r.w, d = s * 2 * (w + h)
        if (d < w) return Qt.point(r.x + d, r.y - out)
        d -= w; if (d < h) return Qt.point(r.x + w + out, r.y + d)
        d -= h; if (d < w) return Qt.point(r.x + w - d, r.y + h + out)
        d -= w; return Qt.point(r.x - out, r.y + h - d)
    }
    function nearest(r, p) { return Qt.point(Math.min(Math.max(p.x, r.x), r.x + r.z), Math.min(Math.max(p.y, r.y), r.y + r.w)) }
    function launch() {
        var a = rectA, b = rectB, n = Math.min(maxBees, Math.round((a.z + a.w + b.z + b.w) / 8)), list = []
        var ca = Qt.point(a.x + a.z / 2, a.y + a.w / 2), cb = Qt.point(b.x + b.z / 2, b.y + b.w / 2)
        var ex = nearest(a, cb), en = nearest(b, ca)                 // the sides facing each other
        cloud = Qt.point((ex.x + en.x) / 2, (ex.y + en.y) / 2)
        for (var i = 0; i < n; i++) {
            var s = (i + Math.random()) / n, k = Math.random()
            list.push({ p0: edgePoint(a, s, 2 + Math.random() * 5), p3: edgePoint(b, (s + (Math.random() - 0.5) * 0.03 + 1) % 1, 2 + Math.random() * 5),
                        r: 6 + 52 * k * k, w: (Math.random() < 0.5 ? -1 : 1) * (5 + 7 * Math.random()), ph: Math.random() * 6.3,
                        delay: Math.random() * 0.25, len: 0.6 + Math.random() * 0.12,
                        buzzF: 20 + Math.random() * 16, buzzP: Math.random() * 6.3, buzzA: 1 + Math.random() * 2 })
        }
        bees = list; beesOut = true; moveBees()
    }
    function covered(x, y) {                       // under the bar, the dock or a pop-up
        for (var k = 0; k < covers.length; k++) { var c = covers[k]; if (x >= c.x && y >= c.y && x < c.x + c.width && y < c.y + c.height) return true }
        return false
    }
    function moveBees() {
        var t = (time - flyStart) / flight, any = false
        for (var i = 0; i < swarm.count; i++) {
            var it = swarm.itemAt(i), b = bees[i]; if (!it) continue
            if (!b) { it.visible = false; continue }
            var u = Math.min(1, Math.max(0, (t - b.delay) / b.len))
            if (u <= 0 || u >= 1) { it.visible = false; if (u <= 0) any = true; continue }
            any = true
            var e = u * u * (3 - 2 * u), q = 1 - e
            // the bee's spot in the ball: circling the middle
            var a = time * b.w + b.ph, cx = cloud.x + Math.cos(a) * b.r, cy = cloud.y + Math.sin(a) * b.r * 0.8
            var mid = 3 * q * e                                    // how much of it is in the ball (most of it, halfway)
            var x = q*q*q*b.p0.x + mid*cx + e*e*e*b.p3.x
            var y = q*q*q*b.p0.y + mid*cy + e*e*e*b.p3.y
            var buzz = Math.sin(Math.PI * u) * b.buzzA          // calm at take-off and landing
            x += Math.sin(time * b.buzzF + b.buzzP) * buzz; y += Math.cos(time * b.buzzF * 1.3 + b.buzzP) * buzz
            it.x = x - 1.5; it.y = y - 1.5
            it.visible = !covered(x, y)
        }
        if (!any) beesOut = false
    }
    onBeesOutChanged: if (!beesOut) for (var i = 0; i < swarm.count; i++) { var it = swarm.itemAt(i); if (it) it.visible = false }

    QW.Window {
        id: layer
        flags: Qt.X11BypassWindowManagerHint | Qt.FramelessWindowHint | Qt.WindowTransparentForInput
             | Qt.WindowDoesNotAcceptFocus | Qt.WindowStaysOnTopHint
        color: "transparent"
        title: "framework-dots-glow"
        x: root.area.x; y: root.area.y
        width: Math.max(1, root.area.width); height: Math.max(1, root.area.height)
        ShaderEffect {
            id: fx
            anchors.fill: parent
            readonly property vector2d size: Qt.vector2d(width, height)
            readonly property vector4d rectA: root.rectA
            readonly property vector4d rectB: root.rectB
            readonly property color color: Kirigami.Theme.highlightColor
            readonly property real time: root.time
            readonly property real flyP: root.flyP
            readonly property real cell: 3
            readonly property real gap: 1
            readonly property real ripple: root.ripple
            readonly property vector2d origin: Qt.vector2d(0, 0)
            readonly property vector4d c0: root.coverAt(0)
            readonly property vector4d c1: root.coverAt(1)
            readonly property vector4d c2: root.coverAt(2)
            readonly property vector4d c3: root.coverAt(3)
            readonly property vector4d c4: root.coverAt(4)
            readonly property vector4d c5: root.coverAt(5)
            readonly property vector4d c6: root.coverAt(6)
            readonly property vector4d c7: root.coverAt(7)
            vertexShader: Qt.resolvedUrl("shaders/glow.vert.qsb")
            fragmentShader: Qt.resolvedUrl("shaders/glow.frag.qsb")
        }
        Repeater {
            id: swarm
            model: root.maxBees
            Rectangle { width: 3; height: 3; radius: 1.5; color: fx.color; visible: false; opacity: fx.opacity }
        }
    }
}

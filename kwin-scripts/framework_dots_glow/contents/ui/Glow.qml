import QtQuick
import QtQuick.Window as QW
import QtWebSockets
import org.kde.kwin
import org.kde.kirigami as Kirigami

// Dot Glow (loaded by main.qml): a narrow dithered band of dots hugging the window you're using, drawn above every other window. When focus
// moves, it lifts off as a swarm of dots that flies over, like bees, and settles round the next window. It's one see-through layer over the screen that only redraws a few times a
// second once settled (60 while it flies), and nothing at all while a window fills the screen.
// KWin keeps its own windows above everything, so the glow leaves out the spots where a panel, the dock, a tray pop-up,
// a notification or a menu sits.
Item {
    id: root
    // the shaders are kept compiled by address too, so they get a new one each start, like this file (see main.qml)
    readonly property string fresh: "?v=" + Date.now()
    // frames a second once settled (Dot Settings: Updates per second); fewer save battery, the ripple just moves in bigger steps
    readonly property real idleFps: { var v = Number(KWin.readConfig("Fps", 2)); return v >= 1 && v <= 10 ? v : 2 }
    property var win: null
    // Pulse to music (Dot Settings): off, on, or ac (only while plugged in)
    readonly property string beatMode: { var v = String(KWin.readConfig("Beat", "off")); return v === "on" || v === "ac" ? v : "off" }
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
    // windows, and redrawing the glow on every mouse movement would make the drag jerky. So the band breaks up where the
    // window was, its dots hopping off outward, and when you let go they swarm back in round the window's new spot.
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
    property real flyLen: flight
    readonly property real flyP: Math.min(1, Math.max(0, (time - flyStart) / flyLen))
    readonly property bool flying: flyP < 1
    property vector4d rectA: Qt.vector4d(0, 0, 0, 0)      // leaving
    property vector4d rectB: Qt.vector4d(0, 0, 0, 0)      // arriving
    property double last: 0
    Timer {
        running: root.shown || root.beesOut || root.spread > 0 || root.spreadTarget > 0
        repeat: true
        interval: root.flying || root.beesOut || root.spread > 0 || root.spreadTarget > 0 ? 16 : root.beat > 0 ? 33 : Math.round(1000 / root.idleFps)   // 60 frames a second while it flies, 30 while a beat settles
        onTriggered: { var n = Date.now(), dt = 0; if (root.last) { dt = Math.min(0.3, (n - root.last) / 1000); root.time += dt; root.ripple += dt * (root.flying ? 1 : 0.2) } if (root.beat > 0) { root.beat *= Math.exp(-dt / 0.16); if (root.beat < 0.02) root.beat = 0 } if (root.focusOn) root.focusP = root.focusNow(); root.last = n; if (root.spread > 0 || root.spreadTarget > 0) root.moveSpread(dt); else if (root.flying || root.beesOut) root.moveBees() }
        onRunningChanged: root.last = 0
    }

    // ---- Pulse to music: the band swells on each beat ----
    // Only while music plays (any MPRIS player says Playing) and the glow is showing, it connects to framework-dots-beat on
    // 127.0.0.1 (systemd starts it on demand), which hears the sound going to the speakers and sends one number per beat.
    // Each beat redraws at 30 frames a second for about half a second; between beats the glow is as still as ever.
    property real beat: 0
    property bool playing: false
    property var players: []
    property int playerAt: 0
    property bool anyPlaying: false
    function askNextPlayer() {
        if (playerAt < players.length) { askStatus.service = players[playerAt++]; askStatus.call() }
        else playing = anyPlaying
    }
    DBusCall {
        id: listNames
        service: "org.freedesktop.DBus"; path: "/org/freedesktop/DBus"; dbusInterface: "org.freedesktop.DBus"; method: "ListNames"
        onFinished: function (ret) {
            var all = ret && ret.length ? ret[0] : [], list = []
            for (var i = 0; i < all.length; i++) if (String(all[i]).indexOf("org.mpris.MediaPlayer2.") === 0) list.push(String(all[i]))
            root.players = list; root.playerAt = 0; root.anyPlaying = false; root.askNextPlayer()
        }
    }
    DBusCall {
        id: askStatus
        path: "/org/mpris/MediaPlayer2"; dbusInterface: "org.freedesktop.DBus.Properties"; method: "Get"
        arguments: ["org.mpris.MediaPlayer2.Player", "PlaybackStatus"]
        onFinished: function (ret) { if (ret && ret.length && String(ret[0]).indexOf("Playing") >= 0) root.anyPlaying = true; root.askNextPlayer() }
        onFailed: root.askNextPlayer()
    }
    Timer {
        interval: 3000; repeat: true; triggeredOnStart: true
        running: root.beatMode !== "off" && root.shown
        onTriggered: listNames.call()
        onRunningChanged: if (!running) root.playing = false
    }
    // after the helper says no (on battery with "only when plugged in", or no sound tap), or can't be reached: wait a bit
    property bool beatHold: false
    Timer { id: beatRetry; interval: 20000; onTriggered: root.beatHold = false }
    WebSocket {
        id: beatSock
        url: "ws://127.0.0.1:47391/" + (root.beatMode === "ac" ? "ac" : "all")
        active: root.beatMode !== "off" && root.shown && root.playing && !root.beatHold
        onTextMessageReceived: function (m) {
            var v = Number(m)
            if (v > 0) root.beat = Math.max(root.beat, Math.min(1, v))
            else if (m === "battery" || m === "nosound") { root.beatHold = true; beatRetry.restart() }
        }
        onStatusChanged: if ((status === WebSocket.Closed || status === WebSocket.Error) && active) { root.beatHold = true; beatRetry.interval = 20000; beatRetry.restart() }
    }

    // ---- the Focus Timer's round, as a progress ring ----
    // The Focus Timer widget saves its round (or its countdown timer) in its settings; Plasma's scripting reads them out every 10 s. Between
    // reads the ring moves on by the clock. When a focus round ends, the bees burst out round the window and settle back.
    property bool focusRun: false
    property real focusEnd: 0
    property real focusTotal: 1
    property real focusLeft: 0
    property bool focusOn: false
    property real focusP: -1
    function focusNow() {
        if (!focusOn) return -1
        var left = focusRun ? (focusEnd - Date.now()) / 1000 : focusLeft
        return Math.max(0, Math.min(1, 1 - left / Math.max(1, focusTotal)))
    }
    DBusCall {
        id: askTimer
        service: "org.kde.plasmashell"; path: "/PlasmaShell"; dbusInterface: "org.kde.PlasmaShell"; method: "evaluateScript"
        arguments: ['var r = ""; panels().concat(desktops()).forEach(function(c) { c.widgets("local.dottimer").forEach(function(w) { w.currentConfigGroup = ["General"]; r = ["focusRunning", "focusEnd", "focusTotal", "focusLeft", "focusBreak", "timerRunning", "timerEnd", "timerTotal", "timerLeft"].map(function(k) { var v = w.readConfig(k); return v === undefined || v === null ? "" : String(v) }).join("|") }) }); var wn = "", bl = ""; panels().concat(desktops()).forEach(function(c) { c.widgets("local.dotbatterypercent").forEach(function(w) { w.currentConfigGroup = ["General"]; wn = String(w.readConfig("warnAt") || "") }); c.widgets("local.dotcenter").forEach(function(w) { w.currentConfigGroup = ["General"]; bl = String(w.readConfig("bellAt") || "") }) }); print("FDT|" + r + "|FDW|" + wn + "|FDB|" + bl)']
        onFinished: function (ret) {
            // Plasma leaves out settings that are at their default, so a blank one means its default
            var raw = String(ret && ret.length ? ret[0] : "").trim(), i0 = raw.indexOf("FDT|")
            var def = ["false", "0", "1500", "1500", "false", "false", "0", "600", "600"]
            var iw = raw.indexOf("|FDW|"), ib = raw.indexOf("|FDB|")
            if (iw > 0 && ib > iw) { root.warnSeen(Number(raw.slice(iw + 5, ib)) || 0); root.bellAt = raw.slice(ib + 5).trim() }
            var f = i0 < 0 ? [] : raw.slice(i0 + 4, iw > 0 ? iw : undefined).split("|").map(function (v, i) { return v === "" ? def[i] : v })
            var wasEnd = root.focusEnd, wasRun = root.focusRun && root.focusOn
            if (f.length < 9) { root.focusOn = false; root.focusP = -1; return }
            // a focus round (not a break) first; otherwise the countdown timer
            var fRun = f[0] === "true", fLeft = Number(f[3]), fTot = Number(f[2]), brk = f[4] === "true"
            var tRun = f[5] === "true", tLeft = Number(f[8]), tTot = Number(f[7])
            var useF = !brk && (fRun || (fLeft > 0 && fLeft < fTot)), useT = tRun || (tLeft > 0 && tLeft < tTot)
            if (useF || !useT) { root.focusRun = fRun; root.focusEnd = Number(f[1]); root.focusTotal = fTot; root.focusLeft = fLeft }
            else { root.focusRun = tRun; root.focusEnd = Number(f[6]); root.focusTotal = tTot; root.focusLeft = tLeft }
            root.focusOn = useF || useT
            root.focusP = root.focusNow()
            if (wasRun && !root.focusRun && Date.now() >= wasEnd - 2000 && root.cheered !== wasEnd) { root.cheered = wasEnd; root.cheer() }      // it ran out (not paused early), if the clock missed it
            root.planEnd()
        }
    }
    Timer { interval: root.shellPopup ? 1000 : 10000; repeat: true; running: true; triggeredOnStart: true; onTriggered: askTimer.call() }
    // the round's end comes by the clock, not the next look: burst right on time
    Timer {
        id: endsAt
        onTriggered: { if (root.focusOn && root.focusRun && Date.now() >= root.focusEnd - 1500) { root.cheered = root.focusEnd; root.cheer() } }
    }
    property real cheered: 0
    function planEnd() {
        var left = focusOn && focusRun ? focusEnd - Date.now() : -1
        if (left > 0 && cheered !== focusEnd) { endsAt.interval = Math.max(1, left); endsAt.restart() } else endsAt.stop()
    }
    // the round's end: the bees burst out and settle back in
    property real cheerK: 1
    function cheer() {
        if (!shown || dragging) return
        cheerK = 6; makeSpread(); spreadTarget = 1; layer.show(); cheerBack.restart()
    }
    Timer { id: cheerBack; interval: 500; onTriggered: root.spreadTarget = 0 }

    // ---- low battery ----
    // The battery widget notes when it falls to 10%; the glow blinks warning red twice, bursts once and goes back.
    property real warnLast: -1
    property real warn: 0
    function warnSeen(t) {
        var first = warnLast < 0; if (t <= warnLast) return
        warnLast = t
        if (!first || Date.now() - t < 30000) { warnPulse.restart(); cheer() }
    }
    SequentialAnimation {
        id: warnPulse
        // two blinks, so it reads as a warning even next to an orange accent
        NumberAnimation { target: root; property: "warn"; to: 1; duration: 200; easing.type: Easing.OutQuad }
        PauseAnimation { duration: 500 }
        NumberAnimation { target: root; property: "warn"; to: 0.15; duration: 300 }
        NumberAnimation { target: root; property: "warn"; to: 1; duration: 200; easing.type: Easing.OutQuad }
        PauseAnimation { duration: 1200 }
        NumberAnimation { target: root; property: "warn"; to: 0; duration: 1200; easing.type: Easing.InOutQuad }
    }

    // ---- notification bees ----
    // A pop-up notification: a little stream of bees leaves the bell (from under the bar) and lands round it.
    property string bellAt: ""
    property var notifWin: null
    Timer { id: notifSoon; interval: 140; onTriggered: root.notifBees(root.notifWin) }      // its size settles first
    function bellPoint() {
        var m = bellAt.split(","), bx = Number(m[0]), by = Number(m[1]), bar = null
        Workspace.stackingOrder.forEach(function (w) { if (w.dock && !w.deleted && (!bar || w.frameGeometry.y < bar.frameGeometry.y)) bar = w })
        if (!bar || m.length < 2 || isNaN(bx)) return Qt.point(area.width - 160, 8)
        return Qt.point(bar.frameGeometry.x - area.x + bx, bar.frameGeometry.y - area.y + by)
    }
    function notifBees(w) {
        if (!w || w.deleted) return
        var g = w.frameGeometry, p = bellPoint()
        stream(function () { return Qt.point(p.x + (Math.random() - 0.5) * 10, p.y + (Math.random() - 0.5) * 8) }, Qt.vector4d(g.x - area.x, g.y - area.y, g.width, g.height), 90)
    }

    // ---- attention ----
    // A window in the background asks for attention (a finished download, a chat message, a terminal bell): a stream of
    // bees leaves the band round your window and lands round it, or round its taskbar button if it's out of sight.
    property var attnLast: ({})
    function watchAttention(w) {
        if (!w || !w.normalWindow || !w.demandsAttentionChanged) return
        w.demandsAttentionChanged.connect(function () { if (w.demandsAttention) root.attentionBees(w) })
    }
    function attentionBees(w) {
        if (!w || w.deleted || w === Workspace.activeWindow) return
        var key = String(w.internalId), now = Date.now()
        if (attnLast[key] && now - attnLast[key] < 8000) return          // a blinking window gets one stream, not one a second
        attnLast[key] = now
        var g = w.frameGeometry, n = 90
        if (w.minimized || !onDesk(w)) { g = w.iconGeometry; n = 45 }          // its button in the dock
        if (!g || g.width <= 0) return
        var b = Qt.vector4d(g.x - area.x, g.y - area.y, g.width, g.height)
        var from = win && shown ? rectB : Qt.vector4d(area.width / 2 - 40, area.height / 2 - 40, 80, 80)
        var face = nearest(from, Qt.point(b.x + b.z / 2, b.y + b.w / 2))   // leave from the side facing it
        stream(function () { var q = edgePoint(from, Math.random(), 2); return Math.random() < 0.6 ? Qt.point(face.x + (Math.random() - 0.5) * 60, face.y + (Math.random() - 0.5) * 60) : q }, b, n)
    }

    // a stream of n bees from points `from()` gives, through a swirl part-way, landing round rect b
    function stream(from, b, n) {
        if (big || dragging || flying || beesOut || spread > 0 || spreadTarget > 0 || b.z < 8 || b.w < 8) return
        var p = from(), en = nearest(b, p), list = []
        cloud = Qt.point(p.x + (en.x - p.x) * 0.45, p.y + (en.y - p.y) * 0.45)
        for (var i = 0; i < n; i++) {
            var s = (i + Math.random()) / n, k = Math.random()
            list.push({ p0: from(), p3: edgePoint(b, s, 2 + Math.random() * 4),
                        r: 4 + 22 * k * k, w: (Math.random() < 0.5 ? -1 : 1) * (5 + 7 * Math.random()), ph: Math.random() * 6.3,
                        delay: Math.random() * 0.2, len: 0.62 + Math.random() * 0.14,
                        buzzF: 20 + Math.random() * 16, buzzP: Math.random() * 6.3, buzzA: 1 + Math.random() * 2 })
        }
        beeStart = time; beeFlight = 1.0; bees = list; beesOut = true
        for (var j = 0; j < swarm.count; j++) { var it = swarm.itemAt(j); if (it) { it.width = it.height = 3; it.radius = 1.5 } }
        moveBees()
    }

    // what the glow stays under: everything KWin keeps above ordinary windows (up to 8 of them)
    property var covers: []
    function coverAt(i) { var c = covers[i]; return c ? Qt.vector4d(c.x, c.y, c.width, c.height) : Qt.vector4d(0, 0, 0, 0) }
    function onDesk(w) { return w.onAllDesktops || w.desktops.indexOf(Workspace.currentDesktop) >= 0 }
    function overhead(w) { return !w.deleted && w.layer >= 3 && String(w.caption).indexOf("framework-dots-glow") !== 0 && !w.minimized && !w.hidden && onDesk(w) }
    function recover() {
        var out = [], list = Workspace.stackingOrder, pop = false
        for (var i = 0; i < list.length; i++) {
            var w = list[i]; if (!overhead(w)) continue
            if (!w.dock && !w.notification && !w.criticalNotification && String(w.resourceClass).indexOf("plasmashell") >= 0) pop = true
            if (out.length >= 8) continue
            var g = w.frameGeometry; if (g.width > 0) out.push(Qt.rect(g.x - area.x, g.y - area.y, g.width, g.height))
        }
        covers = out
        if (pop !== shellPopup) { shellPopup = pop; askTimer.call() }
    }
    // A Plasma pop-up (the Focus Timer's among them) is open: ask about the timer every second meanwhile, and once
    // more as it closes, so a round shows straight away. Otherwise every 10 s is plenty.
    property bool shellPopup: false
    // many changes come in bursts: count once, a moment after the last one
    Timer { id: recoverSoon; interval: 30; onTriggered: root.recover() }
    function queueRecover() { if (recoverSoon) recoverSoon.restart() }     // (null while the script is being torn down)
    // a closing pop-up stays in KWin's list for its fade-out: look again once it has surely gone
    Timer { id: lateRecover; interval: 900; onTriggered: root.recover() }
    function watchCover(w) { if (!w) return
        if (w.hiddenChanged) w.hiddenChanged.connect(queueRecover)          // pop-ups can hide instead of closing
        if (w.layer >= 3) { w.frameGeometryChanged.connect(queueRecover); queueRecover() } }
    Connections {
        target: Workspace
        function onWindowAdded(w) { root.watchCover(w); root.watchAttention(w); if (w && (w.notification || w.criticalNotification)) { root.notifWin = w; notifSoon.restart() } }
        function onWindowRemoved() { root.queueRecover(); lateRecover.restart() }
        function onWindowActivated() { root.queueRecover() }
        function onCurrentDesktopChanged() { root.queueRecover(); root.deskSwitch() }
    }

    // ---- swiping between desktops ----
    // KWin hands the same three-finger swipe that switches desktops to these too (it doesn't take it away from the switch).
    // When a swipe starts the bees lift off the window's outline and fly straight out to the nearest edge of the screen,
    // then drift along the edges while the fingers stay down. Past halfway they head for the window that will be in
    // front on the desktop you're swiping to; back under that, they return to the edges. A swipe that doesn't switch
    // sends them home; the switch itself brings them in from wherever they are.
    property bool swiping: false
    property var swipeHead: null                  // the window they're heading for, before the switch
    property vector4d edgeR: Qt.vector4d(0, 0, 0, 0)
    SwipeGestureHandler {
        direction: SwipeGestureHandler.Left; fingerCount: 3; deviceType: SwipeGestureHandler.Touchpad
        onProgressChanged: root.swipeTo(progress, 1)
        onActivated: swipeDone.restart()
        onCancelled: swipeDone.restart()
    }
    SwipeGestureHandler {
        direction: SwipeGestureHandler.Right; fingerCount: 3; deviceType: SwipeGestureHandler.Touchpad
        onProgressChanged: root.swipeTo(progress, -1)
        onActivated: swipeDone.restart()
        onCancelled: swipeDone.restart()
    }
    function swipeTo(pr, step) {             // step: which desktop the swipe goes to, +1 the next one, -1 the one before
        if (!swiping) {
            if (pr < 0.03 || !win || !shown || dragging) return
            swiping = true; swipeDone.stop(); toEdges(true)
        }
        if (!swipeHead && pr >= 0.55) { var n = nextWin(step); if (n) { swipeHead = n; rectB = rectOf(n); screenSwarm(true) } }
        else if (swipeHead && pr < 0.4) { swipeHead = null; toEdges(false) }
    }
    function rectOf(w) { var g = w.frameGeometry; return Qt.vector4d(g.x - area.x, g.y - area.y, g.width, g.height) }
    function fills(w) { var g = w.frameGeometry, m = Workspace.clientArea(KWin.MaximizeArea, w); return w.fullScreen || (g.width >= m.width - 2 && g.height >= m.height - 2) }
    // the window KWin puts in front on the desktop next door: the top one there
    function nextWin(step) {
        var ds = Workspace.desktops, i = ds.indexOf(Workspace.currentDesktop), j = i + step
        if (i < 0 || j < 0 || j >= ds.length) return null
        var list = Workspace.stackingOrder
        for (var k = list.length - 1; k >= 0; k--) {
            var w = list[k]
            if (usable(w) && !w.onAllDesktops && w.desktops.indexOf(ds[j]) >= 0) return fills(w) ? null : w
        }
        return null
    }
    // where a line from c through p leaves the rectangle E, and that point's place (0..1) round E's edge
    function edgeS(c, p, E) {
        var dx = p.x - c.x, dy = p.y - c.y; if (Math.abs(dx) < 0.01 && Math.abs(dy) < 0.01) dy = -1
        var t = 1e9
        if (dx > 0) t = Math.min(t, (E.x + E.z - p.x) / dx); if (dx < 0) t = Math.min(t, (E.x - p.x) / dx)
        if (dy > 0) t = Math.min(t, (E.y + E.w - p.y) / dy); if (dy < 0) t = Math.min(t, (E.y - p.y) / dy)
        var x = Math.min(E.x + E.z, Math.max(E.x, p.x + dx * t)), y = Math.min(E.y + E.w, Math.max(E.y, p.y + dy * t)), d
        if (Math.abs(y - E.y) < 0.5) d = x - E.x
        else if (Math.abs(x - E.x - E.z) < 0.5) d = E.z + y - E.y
        else if (Math.abs(y - E.y - E.w) < 0.5) d = E.z + E.w + E.x + E.z - x
        else d = 2 * E.z + E.w + E.y + E.w - y
        return d / (2 * (E.z + E.w))
    }
    // out to the edges: from the window's outline (a new swipe) or from wherever the bees are (coming back out)
    function toEdges(fromOutline) {
        var a = fromOutline && win ? v(rel) : rectB, W = area.width, H = area.height, n = maxBees, list = [], old = bees
        edgeR = Qt.vector4d(6, 6, W - 12, H - 12)
        var c = Qt.point(a.x + a.z / 2, a.y + a.w / 2)
        if (fromOutline) resetSpread()
        rectA = a; rectB = Qt.vector4d(c.x, c.y, 0, 0); flyLen = 0.5; flyStart = time        // the band dissolves as they go
        for (var i = 0; i < n; i++) {
            var s = (i + Math.random()) / n, k = Math.random(), h = !fromOutline && old[i] && old[i].x !== undefined ? old[i] : null
            var p0 = h ? Qt.point(h.x, h.y) : edgePoint(a, s, 2 + Math.random() * 5)
            var es = edgeS(c, p0, edgeR), eo = -Math.random() * 40, p3 = edgePoint(edgeR, es, eo)
            var mx = (p0.x + p3.x) / 2, my = (p0.y + p3.y) / 2, len = Math.hypot(p3.x - p0.x, p3.y - p0.y), side = (Math.random() - 0.5) * 0.35 * len
            list.push({ p0: p0, p3: p3, es: es, eo: eo,
                        c: Qt.point(mx - (p3.y - p0.y) / Math.max(1, len) * side, my + (p3.x - p0.x) / Math.max(1, len) * side),
                        r: 6 + 22 * k, w: (Math.random() < 0.5 ? -1 : 1) * (4 + 6 * Math.random()), ph: Math.random() * 6.3,
                        drift: (Math.random() < 0.5 ? -1 : 1) * (0.008 + 0.02 * Math.random()),
                        delay: Math.random() * 0.12, len: 0.7 + Math.random() * 0.15, hold: true,
                        buzzF: 20 + Math.random() * 16, buzzP: Math.random() * 6.3, buzzA: 1 + Math.random() * 2 })
        }
        beeStart = time; beeFlight = 0.6; bees = list; beesOut = true
        for (var j = 0; j < swarm.count; j++) { var it = swarm.itemAt(j); if (it) { it.width = it.height = 3; it.radius = 1.5 } }
        moveBees()
    }
    function endSwipe() { swiping = false; swipeHead = null; swipeDone.stop() }
    // the swipe ended: if no desktop switch has taken the bees within a moment, they go back round the window
    Timer {
        id: swipeDone; interval: 350
        onTriggered: if (root.swiping) {
            root.endSwipe()
            if (root.win && !root.win.deleted && root.onDesk(root.win) && !root.big) { root.rectB = root.v(root.rel); root.screenSwarm(true) }
            else { root.beesOut = false; root.resetSpread() }
        }
    }

    // ---- switching desktops ----
    // The window the glow was on stays behind: let go of it at once (an empty desktop gets no glow), and the next
    // window comes in with the screen swarm below instead of just fading in.
    property double deskAt: 0
    function deskSwitch() {
        deskAt = Date.now()
        if (swiping) { if (win && !win.deleted && !onDesk(win)) letGo.restart() }      // the bees wait for the new window
        else if (win && !win.deleted && !onDesk(win)) { letGo.stop(); win = null }
        // KWin often picks the new desktop's window just before it says the desktop changed: turn that flight round
        else if (win && shown && beesOut && deskAt - launchedAt < 250) screenSwarm()
    }
    readonly property real screenFlight: 1.35
    // bees burst from all round the edge of the screen, swirl as one big ring, then close in on the window's outline
    function screenSwarm(fromHere) {
        if (!fromHere) resetSpread()
        var b = rectB, W = area.width, H = area.height, n = maxBees, list = []
        var edge = Qt.vector4d(6, 6, W - 12, H - 12), ring = Math.min(W, H) * 0.34
        var held = fromHere ? bees : null              // bees already out (a swipe) start from where they are
        cloud = Qt.point(W / 2, H / 2)
        rectA = Qt.vector4d(b.x + b.z / 2, b.y + b.w / 2, 0, 0); flyLen = screenFlight * 0.5; flyStart = time + screenFlight * 0.4   // the band builds up as they land
        for (var i = 0; i < n; i++) {
            var s = (i + Math.random()) / n, k = Math.random(), h = held && held[i] && held[i].x !== undefined ? held[i] : null
            list.push({ p0: h ? Qt.point(h.x, h.y) : edgePoint(edge, s, -Math.random() * 30), p3: edgePoint(b, (s + (Math.random() - 0.5) * 0.04 + 1) % 1, 2 + Math.random() * 5),
                        r: ring * (0.55 + 0.6 * k), w: (Math.random() < 0.8 ? 1 : -1) * (1.4 + 1.6 * Math.random()), ph: 6.2832 * s,
                        delay: Math.random() * 0.18, len: 0.66 + Math.random() * 0.14,
                        buzzF: 20 + Math.random() * 16, buzzP: Math.random() * 6.3, buzzA: 1 + Math.random() * 2 })
        }
        beeStart = time; beeFlight = screenFlight; bees = list; beesOut = true
        for (var j = 0; j < swarm.count; j++) { var it = swarm.itemAt(j); if (it) { it.width = it.height = 3; it.radius = 1.5 } }
        moveBees()
    }
    function justSwitched() { return Date.now() - deskAt < 1500 }

    property var lastWin: null
    property bool shown: false
    function v(r) { return Qt.vector4d(r.x, r.y, r.width, r.height) }
    onRelChanged: {
        if (!win || dragging) return                  // during a drag the band stays where the window was
        if (win !== lastWin && shown && lastWin !== null) {
            if (swiping && win === swipeHead) { rectB = v(rel); endSwipe() }           // the bees are already on their way
            else {
                rectA = rectB; rectB = v(rel)
                if (swiping) { screenSwarm(true); endSwipe() }
                else if (justSwitched()) screenSwarm(); else { flyLen = flight; flyStart = time; launch() }
            }
        }
        else { rectB = v(rel); if (!flying) rectA = rectB }
        lastWin = win
        place()
    }
    onBigChanged: place()
    function place() {
        var was = shown
        shown = !big && !dragging
        if (big) { resetSpread(); fadeIn.stop(); layer.hide(); return }
        if (dragging) {
            if (was || spread > 0) { if (spread <= 0) makeSpread(); spreadTarget = 1 }
            else layer.hide()
            return
        }
        if (!was) {
            if (win) { rectB = v(rel); rectA = rectB }
            if (spread > 0) { spreadTarget = 0; fadeIn.stop(); fx.opacity = 1; layer.show() }      // swarm back
            else if (win && justSwitched()) { fadeIn.stop(); fx.opacity = 1; layer.show(); screenSwarm(swiping); endSwipe() }   // a new desktop
            else { fx.opacity = 0; layer.show(); fadeIn.restart() }
        }
    }
    NumberAnimation { id: fadeIn; target: fx; property: "opacity"; to: 1; duration: 180; easing.type: Easing.OutQuad }
    Component.onCompleted: { pick(); if (win) { rectB = v(rel); rectA = rectB } lastWin = win; Workspace.stackingOrder.forEach(watchCover); Workspace.stackingOrder.forEach(watchAttention); recover(); place() }

    // ---- the swarm ----
    // Each bee lifts off from its own spot on the old outline, a little after its neighbours, and is pulled into one
    // tight swirling ball between the two windows (each bee circling its middle at its own radius, speed and direction,
    // buzzing), which then spreads out again, every bee landing on its own spot on the new outline.
    readonly property int maxBees: 720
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
    property double launchedAt: 0
    function launch() {
        launchedAt = Date.now()
        resetSpread()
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
        beeStart = time; beeFlight = flight; bees = list; beesOut = true
        for (var k = 0; k < swarm.count; k++) { var it = swarm.itemAt(k); if (it) { it.width = it.height = 3; it.radius = 1.5 } }
        moveBees()
    }
    // drag: `spread` runs 0 (the band) .. 1 (all its dots gone). Grabbing a window sends it up, letting go sends it back
    // down, and every dot's place comes from it, so a quick grab-and-release just turns the swarm round mid-way.
    property real spread: 0
    property real spreadTarget: 0
    property real dissolve: 0
    property var spreadBees: []
    // drag variant "follow": the band breaks into bees that chase the window as a loose cloud, each on its own spring
    // (some keep up, some trail behind), and settle back into the band round it when you let go
    function makeSpread() {
        var r = rectB, n = Math.min(maxBees, Math.round(2 * (r.z + r.w) / 4)), list = []
        for (var i = 0; i < n; i++) {
            var s = (i + Math.random()) / n, out = 1 + Math.random() * 9, p0 = edgePoint(r, s, out), k = 25 + Math.random() * 70
            list.push({ s: s, out: out, x: p0.x, y: p0.y, vx: 0, vy: 0, k: k, c: 2 * Math.sqrt(k) * 0.55,
                        rad: 2 + Math.random() * 7, w: (Math.random() < 0.5 ? -1 : 1) * (2 + Math.random() * 4), ph: Math.random() * 6.3,
                        buzzF: 20 + Math.random() * 16, buzzP: Math.random() * 6.3, buzzA: 1 + Math.random() * 1.5 })
        }
        spreadBees = list; beesOut = false
        for (var q = 0; q < swarm.count; q++) { var it = swarm.itemAt(q); if (it) { it.width = it.height = 2.2; it.radius = 1.1 } }
    }
    function resetSpread() {
        spread = 0; spreadTarget = 0; dissolve = 0; cheerK = 1
        for (var i = 0; i < swarm.count; i++) { var it = swarm.itemAt(i); if (it) it.visible = false }
    }
    function moveSpread(dt) {
        var up = spreadTarget > spread
        spread = up ? Math.min(spreadTarget, spread + dt / 0.3) : Math.max(spreadTarget, spread - dt / 0.6)
        dissolve = Math.min(1, spread / 0.4)
        var r = win ? v(rel) : rectB, h = Math.min(dt, 0.04), op = Math.min(1, spread * 2.5)
        for (var i = 0; i < swarm.count; i++) {
            var it = swarm.itemAt(i), b = spreadBees[i]; if (!it) continue
            if (!b || spread <= 0) { it.visible = false; continue }
            var p0 = edgePoint(r, b.s, b.out), a = time * b.w + b.ph
            var tx = p0.x + Math.cos(a) * b.rad * spread * cheerK, ty = p0.y + Math.sin(a) * b.rad * spread * cheerK
            b.vx += (b.k * (tx - b.x) - b.c * b.vx) * h; b.vy += (b.k * (ty - b.y) - b.c * b.vy) * h
            b.x += b.vx * h; b.y += b.vy * h
            var x = b.x + Math.sin(time * b.buzzF + b.buzzP) * b.buzzA, y = b.y + Math.cos(time * b.buzzF * 1.3 + b.buzzP) * b.buzzA
            x = Math.floor(x / 3) * 3 + 1.5; y = Math.floor(y / 3) * 3 + 1.5     // on the band's dot grid
            it.x = x - 1.1; it.y = y - 1.1; it.opacity = op
            it.visible = !covered(x, y)
        }
        if (spread <= 0 && spreadTarget <= 0) resetSpread()
    }

    function covered(x, y) {                       // under the bar, the dock or a pop-up
        for (var k = 0; k < covers.length; k++) { var c = covers[k]; if (x >= c.x && y >= c.y && x < c.x + c.width && y < c.y + c.height) return true }
        return false
    }
    property real beeStart: -100
    property real beeFlight: 1
    function moveBees() {
        var t = (time - beeStart) / beeFlight, any = false
        for (var i = 0; i < swarm.count; i++) {
            var it = swarm.itemAt(i), b = bees[i]; if (!it) continue
            if (!b) { it.visible = false; continue }
            var u = Math.min(1, Math.max(0, (t - b.delay) / b.len))
            if (b.hold) u = Math.min(u, 0.999)
            if (u <= 0 || u >= 1) { it.visible = false; if (u <= 0) any = true; b.x = b.p0.x; b.y = b.p0.y; continue }
            any = true
            var e = u * u * (3 - 2 * u), q = 1 - e
            // the bee's spot in the ball: circling the middle (or its own spot, flying out to the edges)
            var o = b.c || cloud, a = time * b.w + b.ph, cx = o.x + Math.cos(a) * b.r, cy = o.y + Math.sin(a) * b.r * 0.8
            // out at the edges they drift along them while the fingers stay down
            if (b.es !== undefined) { var p3 = edgePoint(edgeR, ((b.es + (time - beeStart) * b.drift) % 1 + 1) % 1, b.eo); b.p3 = p3 }
            var mid = 3 * q * e                                    // how much of it is in the ball (most of it, halfway)
            var x = q*q*q*b.p0.x + mid*cx + e*e*e*b.p3.x
            var y = q*q*q*b.p0.y + mid*cy + e*e*e*b.p3.y
            var buzz = Math.sin(Math.PI * u) * b.buzzA          // calm at take-off and landing
            x += Math.sin(time * b.buzzF + b.buzzP) * buzz; y += Math.cos(time * b.buzzF * 1.3 + b.buzzP) * buzz
            it.x = x - 1.5; it.y = y - 1.5; it.opacity = 1; b.x = x; b.y = y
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
            // (KDE's colours only resolve inside the window, so the warning red is mixed in here)
            readonly property color color: Qt.tint(Kirigami.Theme.highlightColor, Qt.rgba(1, 0.24, 0.18, root.warn))      // #ff3d2e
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
            vertexShader: Qt.resolvedUrl("shaders/glow.vert.qsb") + root.fresh
            readonly property real dissolve: root.dissolve
            readonly property real ring: root.focusP
            readonly property real beat: root.beat
            fragmentShader: Qt.resolvedUrl("shaders/glow.frag.qsb") + root.fresh
        }
        Repeater {
            id: swarm
            model: root.maxBees
            Rectangle { width: 3; height: 3; radius: 1.5; color: fx.color; visible: false }
        }
    }
}

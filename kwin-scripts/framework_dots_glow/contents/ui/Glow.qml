import QtQuick
import QtQuick.Window as QW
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
        else if (w && w.desktopWindow) { letGo.stop(); swipeDone.stop(); root.swiping = false; root.win = null }   // desktop clicked, or an empty one: no glow
        else if (!w) letGo.restart()
        // pop-ups, menus and the panels keep the glow where it is
    }
    Connections { target: Workspace; function onWindowActivated() { root.pick() } }
    Connections { target: root.win; function onMinimizedChanged() { root.pick() } function onFullScreenChanged() { root.place() } function onClosed() { root.win = null } }
    // While a window is dragged the glow steps aside: KWin draws its own layers on the thread that moves windows, and
    // redrawing the glow on every mouse movement would make the drag jerky. So the band breaks up where the window was,
    // its dots hopping off outward, and when you let go they swarm back in round the window's new spot.
    // Resizing does the same, or with Resize=stay the plain band keeps to the edge, which is a little less work.
    readonly property bool resizeStays: String(KWin.readConfig("Resize", "scatter")) === "stay"
    readonly property bool dragging: !!win && (win.move || (win.resize && !resizeStays))
    onDraggingChanged: place()

    readonly property rect area: Workspace.virtualScreenGeometry
    readonly property rect geo: boxed ? boxRect() : win ? win.frameGeometry : Qt.rect(0, 0, 0, 0)
    readonly property bool big: {                 // nothing to outline when it fills the screen
        if (boxed) return false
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
    // (a file of its own: it needs Qt's WebSockets, an extra on many systems, and without it the glow itself still has to load)
    readonly property bool listening: beatMode !== "off" && shown && playing && !beatHold
    property bool beatWanted: false
    onListeningChanged: if (listening) beatWanted = true
    function heard(m) {
        var v = Number(m)
        if (v > 0) beat = Math.max(beat, Math.min(1, v))
        else if (m === "battery" || m === "nosound") lost()
    }
    function lost() { beatHold = true; beatRetry.restart() }
    Loader {
        id: beatSock
        active: root.beatWanted && root.beatMode !== "off"; source: Qt.resolvedUrl("Beat.qml") + root.fresh
        onLoaded: {
            item.url = Qt.binding(() => "ws://127.0.0.1:47391/" + (root.beatMode === "ac" ? "ac" : "all")); item.active = Qt.binding(() => root.listening)
            item.heard.connect(root.heard); item.lost.connect(root.lost)
        }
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
        // its bar is the panel of the size the bell gave, or the topmost one if none is
        var docks = Workspace.stackingOrder.filter(function (w) { return w.dock && !w.deleted })
        var same = docks.filter(function (w) { return Math.abs(w.frameGeometry.width - Number(m[2])) < 3 && Math.abs(w.frameGeometry.height - Number(m[3])) < 3 })
        ;(same.length ? same : docks).forEach(function (w) { if (!bar || w.frameGeometry.y < bar.frameGeometry.y) bar = w })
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
        w.demandsAttentionChanged.connect(function () { if (root && w.demandsAttention) root.attentionBees(w) })      // (no root: a copy of this from before it was switched off or updated)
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
    function overhead(w) { return !w.deleted && w.layer >= 3 && !(w === boxWin && !boxUnder) && String(w.caption).indexOf("framework-dots-glow") !== 0 && !w.minimized && !w.hidden && onDesk(w) }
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
        function onWindowAdded(w) { root.lookForBox(w); root.watchCover(w); root.watchAttention(w); if (w && (w.notification || w.criticalNotification)) { root.notifWin = w; notifSoon.restart() } }
        function onWindowRemoved(w) { if (w && w === root.boxWin) root.endBox(); root.queueRecover(); lateRecover.restart() }
        function onWindowActivated() { root.queueRecover() }
        function onCurrentDesktopChanged() { root.queueRecover(); root.deskSwitch() }
    }

    // ---- swiping between desktops ----
    // KWin hands the same three-finger swipe that switches desktops to these too (it doesn't take it away from the switch).
    // It works like grabbing a window: the band breaks into bees, each on its own spring, and they chase an outline that
    // moves from your window to the one that will be in front on the desktop you're swiping to, as far as the fingers
    // have gone (loosening into a cloud on the way). A slow or paused swipe just keeps them hovering where it is; a fast
    // one makes them stream after it. Let go and they settle round the new window, or spring back if it didn't switch.
    property bool swiping: false
    property real swipeP: 0
    property vector4d swipeFrom: Qt.vector4d(0, 0, 0, 0)
    property bool swipeOut: false                 // the desktop you're swiping to is empty
    property var swipeTo4: null                   // the next window's outline, or null (an empty desktop, or none that way)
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
            if (pr < 0.02 || !win || !shown || dragging || boxed) return
            var n = nextWin(step)
            swiping = true; swipeDone.stop(); swipeFrom = v(rel); swipeTo4 = n ? rectOf(n) : null; swipeOut = !n && emptyNext(step)
            if (spread <= 0) makeSpread()             // (still settling from the last swipe: they carry on from there)
            spreadTarget = 1
        }
        swipeP = Math.max(0, Math.min(1, pr))
    }
    function rectOf(w) { var g = w.frameGeometry; return Qt.vector4d(g.x - area.x, g.y - area.y, g.width, g.height) }
    function fills(w) { var g = w.frameGeometry, m = Workspace.clientArea(KWin.MaximizeArea, w); return w.fullScreen || (g.width >= m.width - 2 && g.height >= m.height - 2) }
    // the desktop next door has no windows
    function emptyNext(step) {
        var d = Workspace.desktops[Workspace.desktops.indexOf(Workspace.currentDesktop) + step]
        return !!d && !Workspace.stackingOrder.some(function(w) { return !w.deleted && usable(w) && (w.onAllDesktops || w.desktops.indexOf(d) >= 0) })
    }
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
    // how far along the swipe the bees' outline is (eased), and that outline
    readonly property real swipeE: { var t = Math.min(1, swipeP * 1.15); return t * t * (3 - 2 * t) }
    function swipeRect() {
        var a = swipeFrom, b = swipeTo4 || swipeFrom, e = swipeE
        return Qt.vector4d(a.x + (b.x - a.x) * e, a.y + (b.y - a.y) * e, a.z + (b.z - a.z) * e, a.w + (b.w - a.w) * e)
    }
    // the swipe ended: if no desktop switch has taken the bees within a moment, they spring back round the window
    Timer {
        id: swipeDone; interval: 350
        onTriggered: if (root.swiping) { root.swiping = false; root.spreadTarget = 0 }
    }

    // ---- switching desktops ----
    // The window the glow was on stays behind: let go of it at once, and the next window comes in with the screen swarm
    // below instead of just fading in. On an empty desktop the dots fly off to the sides, as when a window is closed.
    property double deskAt: 0
    function deskSwitch() {
        deskAt = Date.now()
        var gone = win && !win.deleted && !onDesk(win)
        if (swiping && gone && deskEmpty()) { swiping = false; swipeDone.stop(); letGo.stop(); win = null }
        else if (swiping) { if (gone) letGo.restart() }      // the bees wait for the new window
        else if (win && !win.deleted && !onDesk(win)) { letGo.stop(); win = null }
    }
    // (KWin gives an empty desktop the focus just before it says that the desktop changed, so the focus counts first)
    function deskEmpty() { var w = Workspace.activeWindow; return !!w && w.desktopWindow || !Workspace.stackingOrder.some(function(w) { return !w.deleted && usable(w) && onDesk(w) }) }
    readonly property real screenFlight: 1.1
    // the outline of the screen a rectangle is on, just out of sight
    function sides(b) {
        var g = area
        try { g = Workspace.screenAt(Qt.point(area.x + b.x + b.z / 2, area.y + b.y + b.w / 2)).geometry } catch (e) {}
        return Qt.vector4d(g.x - area.x - 8, g.y - area.y - 8, g.width + 16, g.height + 16)
    }
    readonly property vector4d nowhere: Qt.vector4d(-2000, -2000, 10, 10)
    // nothing had the glow before: bees come in from all round the edge of the screen, straight to the window's outline
    function screenSwarm() {
        resetSpread()
        var b = rectB
        rectA = Qt.vector4d(b.x + b.z / 2, b.y + b.w / 2, 0, 0); flyLen = screenFlight * 0.5; flyStart = time + screenFlight * 0.4   // the band builds up as they land
        fly(sides(b), b, maxBees, screenFlight)
    }
    // The reverse, when the window goes (minimised, closed, or filling the screen) and no other takes the glow: the band breaks up
    // and its dots fly off to the edges. If a window does take it, now or on the way, they turn round and fly there instead.
    // Maximising and back: the dots ride on the window's edge, in the time and with the easing of framework_dots_maximize (300 ms at
    // KDE's normal animation speed, which is 1.5 times Kirigami's long one)
    readonly property real rideTime: Math.max(0.05, Kirigami.Units.longDuration * 1.5 / 1000)
    property double rideAt: 0
    property var filled: null                     // the window that last filled the screen
    property bool leaving: false
    property vector4d leftAt: Qt.vector4d(0, 0, 0, 0)
    function inAir(list, r) { return list.map(function (b) { var p = b.x !== undefined ? b : edgePoint(r, b.s, b.out); return { s: b.s, x: p.x, y: p.y } }) }
    function leave() {
        var r = Qt.vector4d(rectB.x, rectB.y, rectB.z, rectB.w)       // (a copy: plain rectB would change along below)
        var from = spread > 0 ? inAir(spreadBees, r) : beesOut && bees.length && !bees[0].p0 ? inAir(bees, beeA) : null
        resetSpread(); fadeIn.stop(); fx.opacity = 1
        leaving = true; leftAt = r
        // (not when you've only just switched to a window that was big already: that one doesn't grow)
        if (win && win === lastWin && !win.minimized && fills(win) && !(beesOut && beeStart === time)) {
            var g = rectOf(win)
            rectA = nowhere; rectB = nowhere
            fly(r, g, from ? from.length : maxBees, rideTime, from, true); return
        }
        rectA = from ? nowhere : r; rectB = nowhere; flyLen = flight; flyStart = time
        fly(r, sides(r), from ? from.length : maxBees, screenFlight, from)
        bees.forEach(function (b) { b.wait = true; b.delay *= 0.5 })        // seen from the start: the band turns into them
        moveBees()
    }
    // from filling the screen back to a window
    function rideBack() {
        var from = leaving && beesOut ? inAir(bees, leftAt) : null, m = Workspace.clientArea(KWin.MaximizeArea, win)
        leaving = false; resetSpread(); fadeIn.stop(); fx.opacity = 1
        rectA = nowhere; flyLen = rideTime + 0.024; flyStart = time
        fly(Qt.vector4d(m.x - area.x, m.y - area.y, m.width, m.height), rectB, from ? from.length : maxBees, rideTime, from, true)
    }
    function comeBack() {
        var early = time - beeStart < 0.12, from = early ? null : inAir(bees, leftAt)
        leaving = false; fadeIn.stop(); fx.opacity = 1
        rectA = early ? leftAt : nowhere; flyLen = flight; flyStart = time
        if (early) launch(); else { resetSpread(); fly(leftAt, rectB, from.length, flight, from) }
    }
    function justSwitched() { return Date.now() - deskAt < 1500 }

    property var lastWin: null
    property bool shown: false
    property bool started: false                  // (the first one just fades in)
    function v(r) { return Qt.vector4d(r.x, r.y, r.width, r.height) }
    onRelChanged: {
        if (handing) return
        if (boxed) { rectB = v(rel); if (!flying) rectA = rectB; return }
        if (!win || dragging) return                  // during a drag the band stays where the window was
        if (win === lastWin && shown && (win.minimized || fills(win))) return      // about to leave: from where it was
        if (win !== lastWin && shown && lastWin !== null) {
            if (swiping) {
                swiping = false; swipeDone.stop(); rectB = v(rel)
                if (behind() > Math.max(40, 0.25 * Math.hypot(rectB.x + rectB.z / 2 - swipeFrom.x - swipeFrom.z / 2, rectB.y + rectB.w / 2 - swipeFrom.y - swipeFrom.w / 2))) flyOn(); else { rectA = rectB; spreadTarget = 0 }      // a quick swipe leaves them behind: they fly the rest. Else settle round it
            }
            else if (Date.now() - boxAt < 1000) go(v(rel))      // Dot Search opened it: on from where they are
            else {
                rectA = rectB; rectB = v(rel)
                flyLen = flight; flyStart = time; launch()
            }
        }
        else { rectB = v(rel); if (!flying) rectA = rectB }
        lastWin = win
        place()
    }
    onBigChanged: place()
    function place() {
        if (handing) return
        var was = shown
        shown = !big && !dragging
        if (big) {
            // (at once for a game or a video, and when you switch to a desktop with windows: the next one brings its own swarm)
            var atOnce = !!win && win.fullScreen || justSwitched() && !(!win && deskEmpty())
            if (win && !win.minimized && fills(win)) filled = win          // (asked again: `big` can be a moment behind)
            else if (win && win.minimized) filled = null
            if (!atOnce && (was || spread > 0)) { leave(); return }
            if (!atOnce && leaving) return
            leaving = false; resetSpread(); fadeIn.stop(); layer.hide(); return
        }
        if (dragging) {
            leaving = false
            if (was || spread > 0) { if (spread <= 0) makeSpread(); spreadTarget = 1 }
            else layer.hide()
            return
        }
        if (!was) {
            if (win) { rectB = v(rel); rectA = rectB }
            if (win && win === filled && started && !justSwitched() && spread <= 0) { filled = null; rideBack(); layer.show() }
            else if (leaving && beesOut) comeBack()
            else if (spread > 0) { spreadTarget = 0; fadeIn.stop(); fx.opacity = 1; layer.show() }      // swarm back
            else if (win && started) { fadeIn.stop(); fx.opacity = 1; screenSwarm(); layer.show() }   // (showing draws at once: the band would flash first)
            else { fx.opacity = 0; layer.show(); fadeIn.restart() }
        }
    }
    NumberAnimation { id: fadeIn; target: fx; property: "opacity"; to: 1; duration: 180; easing.type: Easing.OutQuad }
    Component.onCompleted: { pick(); if (win) { rectB = v(rel); rectA = rectB } lastWin = win; Workspace.stackingOrder.forEach(watchCover); Workspace.stackingOrder.forEach(watchAttention); recover(); place(); started = true }

    // ---- Dot Search ----
    // While it's open the glow sits round its box. Its window says where that is in its name, in hundredths of the window: "Dot Search
    // LEFT TOP WIDTH HEIGHT", and "under" when something lies over the box. Without the numbers (another entrance is chosen, or
    // animations are off) the glow stays where it is, under it.
    property var boxWin: null
    property var boxPart: [0, 0, 1, 1]
    property bool boxUnder: false
    property bool boxed: false
    property bool handing: false                  // on its way from a window to the box or back: the rest waits
    property double boxAt: 0                      // when it last let go of the box
    function boxRect() { var g = boxWin.frameGeometry, p = boxPart; return Qt.rect(g.x + g.width * p[0], g.y + g.height * p[1], g.width * p[2], g.height * p[3]) }
    function lookForBox(w) {
        if (!w || String(w.resourceClass).indexOf("plasmashell") < 0 || String(w.caption).indexOf("Dot Search") !== 0) return
        w.captionChanged.connect(function () { if (root) root.readBox(w) }); readBox(w)
    }
    function readBox(w) {
        var m = w.deleted ? null : /^Dot Search ([\d.]+) ([\d.]+) ([\d.]+) ([\d.]+)( under)?/.exec(String(w.caption))
        if (!m) { if (w === boxWin) endBox(); return }
        boxPart = m.slice(1, 5).map(function (x) { return Number(x) / 100 }); boxUnder = !!m[5]
        if (boxWin !== w) { if (boxed) endBox(); boxWin = w; boxSoon.restart() }
        queueRecover()
    }
    Timer { id: boxSoon; interval: 20; onTriggered: root.startBox() }      // the search itself comes first
    function startBox() {
        if (!boxWin || boxWin.deleted || boxed || dragging) return
        var was = shown
        handing = true; boxed = true; shown = true; swiping = false; swipeDone.stop(); handing = false
        fadeIn.stop(); fx.opacity = 1
        var b = v(rel)
        if (was || leaving && beesOut) go(b)
        else {                                    // nothing had the glow: they come in from round about
            var g = boxWin.frameGeometry, dx = Math.min(0.17 * g.width, 0.8 * (b.x + area.x - g.x)), dy = 0.13 * g.height
            resetSpread(); rectA = nowhere; rectB = b; flyLen = flight * 0.5; flyStart = time + flight * 0.45
            fly(Qt.vector4d(b.x - dx, b.y - dy, b.z + 2 * dx, b.w + 2 * dy), b, 240, flight)
        }
        leaving = false; layer.show()
    }
    function endBox() {
        boxSoon.stop()
        if (!boxed) { boxWin = null; return }
        handing = true; boxed = false; boxWin = null; handing = false
        boxAt = Date.now(); lastWin = win
        if (!big) { go(v(rel)); return }
        // back to nothing, or to a window that fills the screen: they fly off outwards
        var r = Qt.vector4d(rectB.x, rectB.y, rectB.z, rectB.w), from = beesOut && bees.length && !bees[0].p0 ? inAir(bees, beeA) : null
        shown = false; resetSpread()
        if (win && !win.minimized && fills(win)) filled = win
        if (win && win.fullScreen) { beesOut = false; layer.hide(); return }
        leaving = true; leftAt = r; rectA = from ? nowhere : r; rectB = nowhere; flyLen = flight; flyStart = time
        fly(r, sides(r), from ? from.length : 240, 0.95, from)
        bees.forEach(function (b) { b.wait = true; b.delay *= 0.5 })
        moveBees()
    }
    // the glow goes to b from where it is, also while it's still flying
    function go(b) {
        var from = beesOut && bees.length && !bees[0].p0 && (leaving || time - beeStart < 0.75 * beeFlight) ? inAir(bees, beeA) : null
        if (!from) { rectA = rectB; rectB = b; flyLen = flight; flyStart = time; launch(); return }
        var a = leaving ? leftAt : Qt.vector4d(rectB.x, rectB.y, rectB.z, rectB.w)
        rectA = nowhere; rectB = b; flyLen = flight; flyStart = time
        resetSpread(); fly(a, b, from.length, flight, from)
    }

    // ---- the swarm ----
    // Each bee lifts off from its own spot on the old outline, a little after its neighbours, and streams to a spot on the new
    // one. On the way the outline itself moves and changes shape from one window to the other, and every bee keeps near it,
    // circling and running along it a little: so they never bunch up in the middle of a window.
    readonly property int maxBees: 720
    property var bees: []
    property bool beesOut: false
    property point cloud: Qt.point(0, 0)                  // where a small stream (a notification) swirls on its way
    property vector4d beeA: Qt.vector4d(0, 0, 0, 0)       // the outlines they fly between
    property vector4d beeB: Qt.vector4d(0, 0, 0, 0)
    function edgePoint(r, s, out) {                // a point s (0..1, clockwise from top-left) along r's edge, `out` px outside
        var w = r.z, h = r.w, d = s * 2 * (w + h)
        if (d < w) return Qt.point(r.x + d, r.y - out)
        d -= w; if (d < h) return Qt.point(r.x + w + out, r.y + d)
        d -= h; if (d < w) return Qt.point(r.x + w - d, r.y + h + out)
        d -= w; return Qt.point(r.x - out, r.y + h - d)
    }
    function nearest(r, p) { return Qt.point(Math.min(Math.max(p.x, r.x), r.x + r.z), Math.min(Math.max(p.y, r.y), r.y + r.w)) }
    // from: loose bees that carry on from where they are, instead of new ones lifting off
    // ride: all together on the window's edge, instead of each in its own time (24 ms in: KWin's animation starts with the
    // window's next picture; measured)
    function fly(a, b, n, secs, from, ride) {
        var list = []; rideAt = Date.now()
        for (var i = 0; i < n; i++) {
            var o = from ? from[i] : null, s = o ? o.s : (i + Math.random()) / n, k = Math.random(), out = 2 + Math.random() * 5, p = edgePoint(a, s, out)
            list.push({ s: s, run: (Math.random() - 0.5) * 0.16, out: out, dx: o ? o.x - p.x : 0, dy: o ? o.y - p.y : 0, wait: !!o,
                        r: 5 + 42 * k * k, w: (Math.random() < 0.5 ? -1 : 1) * (3 + 5 * Math.random()), ph: Math.random() * 6.3,
                        delay: Math.random() * (o ? 0.12 : 0.25), len: 0.62 + Math.random() * 0.12,
                        buzzF: 20 + Math.random() * 16, buzzP: Math.random() * 6.3, buzzA: 1 + Math.random() * 2 })
            if (ride) { var l = list[i]; l.ride = l.wait = true; l.delay = 0.024 / secs; l.len = 0.97 + Math.random() * 0.03; l.run = 0; l.r = 1 + 9 * k * k }
        }
        beeA = a; beeB = b; beeStart = time; beeFlight = secs; bees = list; beesOut = true
        for (var j = 0; j < swarm.count; j++) { var it = swarm.itemAt(j); if (it) { it.width = it.height = 3; it.radius = 1.5 } }
        moveBees()
    }
    function launch() {
        resetSpread()
        fly(rectA, rectB, Math.min(maxBees, Math.round((rectA.z + rectA.w + rectB.z + rectB.w) / 8)), flight)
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
        var r = rectB, n = Math.min(maxBees, Math.round(2 * (r.z + r.w) / 4)), list = [], air = beesOut ? bees : []      // (still in the air: they turn from where they are)
        for (var i = 0; i < n; i++) {
            var s = (i + Math.random()) / n, out = 1 + Math.random() * 9, f = air[i % (air.length || 1)], p0 = f && f.x !== undefined ? f : edgePoint(r, s, out), k = 25 + Math.random() * 70
            list.push({ s: s, out: out, x: p0.x, y: p0.y, vx: 0, vy: 0, k: k, c: 2 * Math.sqrt(k) * 0.55,
                        rad: 2 + Math.random() * 7, w: (Math.random() < 0.5 ? -1 : 1) * (2 + Math.random() * 4), ph: Math.random() * 6.3,
                        buzzF: 20 + Math.random() * 16, buzzP: Math.random() * 6.3, buzzA: 1 + Math.random() * 1.5 })
        }
        spreadBees = list; beesOut = false
        for (var q = 0; q < swarm.count; q++) { var it = swarm.itemAt(q); if (it) { it.width = it.height = 2.2; it.radius = 1.1 } }
    }
    // how far the loose bees are from their places round the window, on average
    function behind() {
        var d = 0, n = spreadBees.length
        for (var i = 0; i < n; i++) { var b = spreadBees[i], p = edgePoint(rectB, b.s, b.out); d += Math.hypot(p.x - b.x, p.y - b.y) }
        return n ? d / n : 0
    }
    // the loose bees fly to the window from where they are, and the band builds up as they land
    function flyOn() {
        var b = rectB, from = spreadBees
        resetSpread()
        rectA = Qt.vector4d(b.x + b.z / 2, b.y + b.w / 2, 0, 0); flyLen = flight * 0.5; flyStart = time + flight * 0.45
        fly(swipeFrom, b, from.length, flight, from)
    }
    function resetSpread() {
        spread = 0; spreadTarget = 0; dissolve = 0; cheerK = 1
        for (var i = 0; i < swarm.count; i++) { var it = swarm.itemAt(i); if (it) it.visible = false }
    }
    function moveSpread(dt) {
        var up = spreadTarget > spread
        spread = up ? Math.min(spreadTarget, spread + dt / 0.3) : Math.max(spreadTarget, spread - dt / 0.6)
        dissolve = Math.min(1, spread / 0.4)
        var r = swiping ? swipeRect() : win ? v(rel) : rectB, h = Math.min(dt, 0.04), op = Math.min(1, spread * 2.5)
        var loose = swiping ? 1 + 4 * Math.sin(Math.PI * swipeE * (swipeOut ? 0.5 : 1)) : 1        // a looser cloud half-way between the windows, or ready to fly off
        if (swiping && !swipeTo4 && !swipeOut) op *= 1 - 0.9 * swipeE                    // nothing to go to: they fade as you swipe
        for (var i = 0; i < swarm.count; i++) {
            var it = swarm.itemAt(i), b = spreadBees[i]; if (!it) continue
            if (!b || spread <= 0) { it.visible = false; continue }
            var p0 = edgePoint(r, b.s, b.out), a = time * b.w + b.ph
            var tx = p0.x + Math.cos(a) * b.rad * spread * cheerK * loose, ty = p0.y + Math.sin(a) * b.rad * spread * cheerK * loose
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
        var t = (time - beeStart) / beeFlight, rode = (Date.now() - rideAt) / 1000 / beeFlight, any = false      // (rode: by the clock, to keep up with the window)
        for (var i = 0; i < swarm.count; i++) {
            var it = swarm.itemAt(i), b = bees[i]; if (!it) continue
            if (!b) { it.visible = false; continue }
            var u = Math.min(1, Math.max(0, ((b.ride ? rode : t) - b.delay) / b.len))
            if (u <= 0 && !b.wait || u >= 1) { it.visible = false; if (u <= 0) any = true; continue }
            any = true
            var e = b.ride ? 1 - Math.pow(1 - u, 3) : u * u * (3 - 2 * u), q = 1 - e, a = time * b.w + b.ph, loose = Math.sin(Math.PI * u) * b.r
            var x, y
            if (b.p0) {              // a small stream
                var mid = 3 * q * e
                x = q*q*q*b.p0.x + mid * (cloud.x + Math.cos(a) * b.r) + e*e*e*b.p3.x; y = q*q*q*b.p0.y + mid * (cloud.y + Math.sin(a) * b.r * 0.8) + e*e*e*b.p3.y
            } else {
                var p = edgePoint(Qt.vector4d(beeA.x * q + beeB.x * e, beeA.y * q + beeB.y * e, beeA.z * q + beeB.z * e, beeA.w * q + beeB.w * e), (b.s + b.run * e + 1) % 1, b.out)
                x = p.x + b.dx * q + Math.cos(a) * loose; y = p.y + b.dy * q + Math.sin(a) * loose
            }
            var buzz = Math.sin(Math.PI * u) * b.buzzA          // calm at take-off and landing
            x += Math.sin(time * b.buzzF + b.buzzP) * buzz; y += Math.cos(time * b.buzzF * 1.3 + b.buzzP) * buzz
            b.x = x; b.y = y
            it.x = x - 1.5; it.y = y - 1.5; it.opacity = 1
            it.visible = !covered(x, y)
        }
        if (!any) beesOut = false
    }
    onBeesOutChanged: {
        if (beesOut) return
        for (var i = 0; i < swarm.count; i++) { var it = swarm.itemAt(i); if (it) it.visible = false }
        if (leaving) { leaving = false; if (!shown) layer.hide() }
    }

    QW.Window {
        id: layer
        // KWin looks for this on its own windows: clicks go through to what's under it. (The flag below isn't enough before Plasma 6.8.)
        readonly property bool outputOnly: true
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

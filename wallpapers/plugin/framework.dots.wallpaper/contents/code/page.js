// Runs in a web page wallpaper before the page's own code: what Wallpaper Engine gives its pages (their settings, the
// music), and a limit on how often they draw. Web.qml puts DOTWARE = { fps, settings, music } in front.
(function () {
    if (window.dotware) return
    // The browser engine's rule against other sites leaves out video calls (WebRTC), so without the internet they're taken
    // away: here, and in frames the page makes.
    function noCalls(w) { try { ["RTCPeerConnection", "webkitRTCPeerConnection", "RTCDataChannel", "WebTransport"].forEach(function (n) { delete w[n] }) } catch (e) {} return w }
    if (!DOTWARE.online) {
        noCalls(window)
        ;[HTMLIFrameElement, HTMLObjectElement].forEach(function (k) {
            var win = Object.getOwnPropertyDescriptor(k.prototype, "contentWindow"), doc = Object.getOwnPropertyDescriptor(k.prototype, "contentDocument")
            Object.defineProperty(k.prototype, "contentWindow", { get: function () { var w = win.get.call(this); return w && noCalls(w) } })
            Object.defineProperty(k.prototype, "contentDocument", { get: function () { var d = doc.get.call(this); if (d && d.defaultView) noCalls(d.defaultView); return d } })
        })
    }
    if (window !== window.top) return
    var fps = DOTWARE.fps, listener = null, ears = [], source = null, silent = new Array(128).fill(0)

    // Drawing: at most fps times a second. (Later and Gone: some pages replace Map and Set with their own.) Pages ask for a frame each time they've drawn one, and would run as fast as the screen.
    var raf = window.requestAnimationFrame.bind(window), Later = window.Map, Gone = window.Set, queue = new Later(), id = 0, last = 0, waiting = false
    function draw(t) {
        var now = queue
        queue = new Later(); waiting = false; last = performance.now()
        now.forEach(function (f, i) { if (!gone.has(i)) try { f(t) } catch (e) { setTimeout(function () { throw e }) } })
        gone.clear()
    }
    var gone = new Gone()
    window.requestAnimationFrame = function (f) {
        queue.set(++id, f)
        if (!waiting) {
            waiting = true
            var wait = 1000 / fps - (performance.now() - last) - 8
            if (wait > 1) setTimeout(function () { raf(draw) }, wait); else raf(draw)
        }
        return id
    }
    window.cancelAnimationFrame = function (i) { if (!queue.delete(i)) gone.add(i) }

    // Settings: handed to the page once it says it's listening
    var told = false
    function tell() {
        if (!listener) return
        told = true
        try { if (listener.applyGeneralProperties) listener.applyGeneralProperties({ fps: fps }) } catch (e) { console.error(e) }
        try { if (listener.applyUserProperties) listener.applyUserProperties(JSON.parse(JSON.stringify(DOTWARE.settings))) } catch (e) { console.error(e) }
    }
    Object.defineProperty(window, "wallpaperPropertyListener", { configurable: true, get: function () { return listener },
        set: function (l) { listener = l; if (document.readyState === "complete") setTimeout(tell, 0) } })
    window.addEventListener("load", function () { setTimeout(tell, 0) })

    // Music: 64 notes, for the left and the right
    window.wallpaperRegisterAudioListener = function (f) { if (typeof f === "function") ears.push(f); else ears = []; open() }
    function hear(notes) { ears.forEach(function (f) { try { f(notes.slice()) } catch (e) { console.error(e) } }) }
    var wanted = false
    function open() {
        if (wanted && ears.length && !source) {
            source = new EventSource(DOTWARE.music)
            source.onmessage = function (m) { var n = m.data.split(",").map(function (v) { return v / 100 }); hear(n.concat(n)) }
            source.onerror = function () { source.close(); source = null; hear(silent) }
        } else if (!wanted && source) { source.close(); source = null; hear(silent) }
    }
    // you changed some in Dot Settings: the page hears about those only, as in Wallpaper Engine
    function change(all) {
        var some = {}, any = false
        Object.keys(all).forEach(function (k) { if (JSON.stringify(all[k]) !== JSON.stringify(DOTWARE.settings[k])) { some[k] = all[k]; any = true } })
        DOTWARE.settings = all
        if (!any) return
        if (this.changed) this.changed(some)
        if (told && listener && listener.applyUserProperties) try { listener.applyUserProperties(JSON.parse(JSON.stringify(some))) } catch (e) { console.error(e) }
    }
    // The pointer: the desktop's icons are in front of the wallpaper, so the browser engine never hears it. The same events, made here.
    var under = null, lastX = 0, lastY = 0, elementAt = document.elementFromPoint.bind(document)
    function send(el, kind, x, y, bubbles, other) {
        var with_ = { bubbles: bubbles, cancelable: bubbles, composed: true, view: window, clientX: x, clientY: y, screenX: x, screenY: y,
                      movementX: x - lastX, movementY: y - lastY, relatedTarget: other || null }
        el.dispatchEvent(new PointerEvent("pointer" + kind, Object.assign({ pointerId: 1, pointerType: "mouse", isPrimary: true }, with_)))
        el.dispatchEvent(new MouseEvent("mouse" + kind, with_))
    }
    function above(el) { var all = []; for (; el; el = el.parentNode) all.push(el); return all }
    function point(x, y) {
        var gone = x < 0 || y < 0
        // Not on the last few pixels: with a taskbar there on Windows no page ever got the pointer in them, and some break there
        if (gone) { x = lastX; y = lastY } else y = Math.min(y, window.innerHeight - 17)
        var el = gone ? null : elementAt(x, y) || document.documentElement, was = under && under.isConnected ? under : null
        if (el !== was) {
            var old = above(was), now = above(el)
            if (was) { send(was, "out", x, y, true, el); old.forEach(function (e) { if (now.indexOf(e) < 0) send(e, "leave", x, y, false, el) }) }
            if (el) { send(el, "over", x, y, true, was); now.reverse().forEach(function (e) { if (old.indexOf(e) < 0) send(e, "enter", x, y, false, was) }) }
            under = el
        }
        if (el) send(el, "move", x, y, true)
        lastX = x; lastY = y
    }
    window.dotware = { change: change, point: point, changed: null, sounds: DOTWARE.sound, sound: function (on) { this.sounds = on }, hear: function (on) { wanted = on; open() } };

    // the rest of what pages may ask for: there, but with nothing to say
    ["wallpaperRegisterMediaStatusListener", "wallpaperRegisterMediaPropertiesListener", "wallpaperRegisterMediaThumbnailListener",
     "wallpaperRegisterMediaPlaybackListener", "wallpaperRegisterMediaTimelineListener", "wallpaperRequestRandomFileForProperty"]
        .forEach(function (n) { window[n] = function () {} })
})()

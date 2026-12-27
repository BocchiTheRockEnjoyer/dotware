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
        if (looking) look()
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

    // Files of yours that you chose in its settings. Pages ask for them as Windows files ("file:///" and the name they were given), which
    // the browser engine refuses: here they're pointed at web.py instead. Only watches the page once you've chosen one.
    var folders = {}, home = DOTWARE.music.replace(".dotware/music", "dotware-own/"), watching = false
    function mine(s) { return typeof s === "string" && s.indexOf("dotware-own") >= 0 ? s.replace(/file:\/*dotware-own(\/|%2F)/gi, home) : s }
    function mend(el) {
        if (el.nodeType !== 1) return
        ;["src", "style", "poster", "href"].forEach(function (a) { var was = el.getAttribute(a), now = mine(was); if (now !== was) el.setAttribute(a, now) })
        if (el.tagName === "STYLE" && mine(el.textContent) !== el.textContent) el.textContent = mine(el.textContent)
    }
    function watch() {
        watching = true
        ;[HTMLImageElement, HTMLMediaElement, HTMLSourceElement].forEach(function (k) {
            var p = Object.getOwnPropertyDescriptor(k.prototype, "src")
            Object.defineProperty(k.prototype, "src", { configurable: true, enumerable: true, get: p.get, set: function (v) { p.set.call(this, mine(String(v))) } })
        })
        new MutationObserver(function (all) {
            all.forEach(function (m) {
                if (m.type === "attributes") mend(m.target)
                else m.addedNodes.forEach(function (n) { mend(n.nodeType === 3 ? n.parentNode || n : n); if (n.querySelectorAll) n.querySelectorAll("[src],[style],[poster],[href],style").forEach(mend) })
            })
        }).observe(document, { subtree: true, childList: true, attributes: true, attributeFilter: ["src", "style", "poster", "href"] })
    }
    // the settings as the page gets them: a copy, with the lists of files in your folders taken out and kept
    function copy(some) {
        some = JSON.parse(JSON.stringify(some))
        var fresh = {}
        Object.keys(some).forEach(function (k) {
            var p = some[k], v = String(p && p.value)
            if (!watching && v.indexOf("dotware-own") === 0) watch()
            if (p && p.type === "directory") { fresh[k] = [folders[k] || [], p.files || [], p.mode]; folders[k] = p.files || []; delete p.files }
        })
        return [some, fresh]
    }
    // folders whose pictures the page wants all at once; others ask for one at a time
    function fill(fresh) {
        Object.keys(fresh).forEach(function (k) {
            var was = fresh[k][0], now = fresh[k][1]
            if (now.length && asking[k]) { window.wallpaperRequestRandomFileForProperty(k, asking[k]); delete asking[k] }
            if (fresh[k][2] !== "fetchall") return
            if (was.length && listener.userDirectoryFilesRemoved) listener.userDirectoryFilesRemoved(k, was)
            if (now.length && listener.userDirectoryFilesAddedOrChanged) listener.userDirectoryFilesAddedOrChanged(k, now.slice())
        })
    }
    var asking = {}          // asked before you had chosen a folder: answered once you have
    window.wallpaperRequestRandomFileForProperty = function (k, f) {
        var all = folders[k] || []
        if (all.length) setTimeout(function () { f(k, all[Math.floor(Math.random() * all.length)]) }, 0); else asking[k] = f
    }

    // Settings: handed to the page once it says it's listening
    var told = false
    function tell() {
        if (!listener) return
        told = true
        var all = copy(DOTWARE.settings)
        try { if (listener.applyGeneralProperties) listener.applyGeneralProperties({ fps: fps }) } catch (e) { console.error(e) }
        try { if (listener.applyUserProperties) listener.applyUserProperties(all[0]) } catch (e) { console.error(e) }
        try { fill(all[1]) } catch (e) { console.error(e) }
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
        empty = null
        if (this.changed) this.changed(some)
        if (!told || !listener) return
        var now = copy(some)
        try { if (listener.applyUserProperties) listener.applyUserProperties(now[0]) } catch (e) { console.error(e) }
        try { fill(now[1]) } catch (e) { console.error(e) }
    }
    // Whether there's anything to see, for a hint in Dot Settings: some pages start with every part switched off. A 3D canvas can
    // only be read in the same breath as it was drawn, so the look itself waits for the next frame, and says so the time after.
    var looking = false, empty = null, small = null
    function look() { looking = false; try { empty = !something() } catch (e) { empty = false } }
    function drawn(c, back) {
        if (!c.width || !c.height) return false
        if (!small) { small = document.createElement("canvas"); small.width = small.height = 256; small = small.getContext("2d", { willReadFrequently: true }) }
        small.fillStyle = back || "#000"; small.fillRect(0, 0, 256, 256); small.imageSmoothingQuality = "high"; small.drawImage(c, 0, 0, 256, 256)
        var d = small.getImageData(0, 0, 256, 256).data
        for (var i = 4; i < d.length; i++) if (Math.abs(d[i] - d[i % 4]) > 3) return true
        return false
    }
    function something() {
        var all = document.body ? document.body.querySelectorAll("*") : [], back = null
        if (all.length > 5000) return true
        for (var i = -1; i < all.length; i++) {
            var el = i < 0 ? document.body : all[i], r = el.getBoundingClientRect(), tag = el.tagName.toLowerCase()
            if (tag === "script" || tag === "style" || r.width * r.height < 16 || r.right <= 0 || r.bottom <= 0 || r.left >= innerWidth || r.top >= innerHeight
                || (el.checkVisibility && !el.checkVisibility({ opacityProperty: true, visibilityProperty: true }))) continue
            if (tag === "canvas" ? drawn(el, back) : tag === "img" ? el.naturalWidth > 0 : tag === "video" ? el.readyState >= 2 : tag === "iframe" || tag === "svg" || tag === "object") return true
            var s = getComputedStyle(el), c = s.backgroundColor
            if (/url|gradient/.test(s.backgroundImage)) return true
            if (!/^(transparent|rgba\(.*, 0\))$/.test(c)) { if (back !== null && back !== c) return true; back = c }
            for (var n = el.firstChild; n; n = n.nextSibling) if (n.nodeType === 3 && n.nodeValue.trim()) return true
        }
        return false
    }
    function blank() { looking = true; setTimeout(function () { if (looking) look() }, 1000); return empty }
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
    window.dotware = { change: change, point: point, blank: blank, changed: null, sounds: DOTWARE.sound, sound: function (on) { this.sounds = on }, hear: function (on) { wanted = on; open() } };

    // the rest of what pages may ask for: there, but with nothing to say
    ["wallpaperRegisterMediaStatusListener", "wallpaperRegisterMediaPropertiesListener", "wallpaperRegisterMediaThumbnailListener",
     "wallpaperRegisterMediaPlaybackListener", "wallpaperRegisterMediaTimelineListener"]
        .forEach(function (n) { window[n] = function () {} })
})()

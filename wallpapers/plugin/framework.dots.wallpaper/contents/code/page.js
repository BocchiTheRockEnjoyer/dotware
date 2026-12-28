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
    // How loud: the engine has only on and off, so what the page plays goes through here, in frames too. The page still reads
    // back the volumes it set itself.
    var loud = DOTWARE.volume, Media = HTMLMediaElement.prototype, real = Object.getOwnPropertyDescriptor(Media, "volume"), set = new WeakMap(), routed = new WeakSet(), playing_ = [], gains = [], Ref = window.WeakRef
    // kept from the start: a page's own "var frames", "parent" or "length" takes the place of the window's
    var up = window.parent, count = Object.getOwnPropertyDescriptor(window, "length").get
    function own(el) { return set.has(el) ? set.get(el) : 1 }
    function level(el) {
        if (!set.has(el)) { set.set(el, real.get.call(el)); playing_ = playing_.filter(function (r) { return r.deref() }); playing_.push(new Ref(el)) }
        real.set.call(el, routed.has(el) ? own(el) : own(el) * loud)
    }
    Object.defineProperty(Media, "volume", { configurable: true, enumerable: true, get: function () { return own(this) },
        set: function (v) { v = +v; if (!(v >= 0 && v <= 1)) { real.set.call(this, v); return } level(this); set.set(this, v); level(this) } })
    var play = Media.play, auto = Object.getOwnPropertyDescriptor(Media, "autoplay")
    Media.play = function () { level(this); return play.apply(this, arguments) }
    Object.defineProperty(Media, "autoplay", { configurable: true, enumerable: true, get: auto.get, set: function (v) { level(this); auto.set.call(this, v) } })
    // what starts by itself; inside a shadow root it's only heard there
    function hearing(root) { ["loadstart", "play"].forEach(function (n) { root.addEventListener(n, function (e) { if (e.target instanceof HTMLMediaElement) level(e.target) }, true) }) }
    var shadow = Element.prototype.attachShadow
    Element.prototype.attachShadow = function () { var root = shadow.apply(this, arguments); hearing(root); return root }
    hearing(document)
    if (window.AudioContext) {
        var connect = AudioNode.prototype.connect, disconnect = AudioNode.prototype.disconnect, ends = new WeakMap(), from = AudioContext.prototype.createMediaElementSource, Source = window.MediaElementAudioSourceNode
        var Live = AudioContext, Speakers = AudioDestinationNode, gain = BaseAudioContext.prototype.createGain
        // the page's way to the speakers, by way of a volume knob
        function knob(to) {
            if (!(to instanceof Speakers) || !(to.context instanceof Live)) return to
            if (!ends.has(to)) { var g = gain.call(to.context); g.gain.value = loud; connect.call(g, to); ends.set(to, g); gains = gains.filter(function (r) { return r.deref() }); gains.push(new Ref(g)) }
            return ends.get(to)
        }
        AudioNode.prototype.connect = function (to) { var a = [].slice.call(arguments); a[0] = knob(to); var r = connect.apply(this, a); return a[0] === to ? r : to }
        AudioNode.prototype.disconnect = function (to) { var a = [].slice.call(arguments); if (a.length) a[0] = knob(to); return disconnect.apply(this, a) }
        AudioContext.prototype.createMediaElementSource = function (el) { var n = from.call(this, el); routed.add(el); level(el); return n }
        window.MediaElementAudioSourceNode = new Proxy(Source, { construct: function (T, a, N) { var n = Reflect.construct(T, a, N); if (a[1] && a[1].mediaElement) { routed.add(a[1].mediaElement); level(a[1].mediaElement) } return n } })
    }
    function volume(v) {
        loud = v
        playing_.forEach(function (r) { var el = r.deref(); if (el) level(el) })
        gains.forEach(function (r) { var g = r.deref(); if (g) g.gain.value = v })
        for (var i = 0, n = count.call(window); i < n; i++) window[i].postMessage({ dotwareVolume: v }, "*")
    }
    // frames hear it from the page they're in, and ask it once when they start
    window.addEventListener("message", function (e) {
        var d = e.data
        if (!d || typeof d !== "object") return
        if (d.dotwareVolume === "?" && e.source) e.source.postMessage({ dotwareVolume: loud }, "*")
        else if (typeof d.dotwareVolume === "number" && window !== window.top && e.source === up) volume(Math.max(0, Math.min(1, d.dotwareVolume)))
        else return
        e.stopImmediatePropagation()
    }, true)
    if (window !== window.top) { up.postMessage({ dotwareVolume: "?" }, "*"); return }
    // the screen in the same pixels as the window (see Web.qml)
    if (DOTWARE.scale && DOTWARE.scale !== 1) ["width", "height", "availWidth", "availHeight"].forEach(function (k) {
        var v = Math.round(screen[k] * DOTWARE.scale)
        Object.defineProperty(screen, k, { configurable: true, get: function () { return v } })
    })
    var fps = DOTWARE.fps, listener = null, ears = [], source = null, silent = new Array(128).fill(0)

    // Drawing: at most fps times a second. (Later and Gone: some pages replace Map and Set with their own.) Pages ask for a frame each time they've drawn one, and would run as fast as the screen.
    var raf = window.requestAnimationFrame.bind(window), Later = window.Map, Gone = window.Set, queue = new Later(), id = 0, last = 0, waiting = false
    function draw(t) {
        var now = queue
        queue = new Later(); waiting = false
        // counted from when this one was due, so that a screen whose refresh doesn't divide evenly (90 or 144 Hz) isn't drawn on more
        var at = performance.now(), step = 1000 / fps
        last = at - last < 2 * step ? last + step : at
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
    var wanted = false, misses = 0
    function open() {
        if (wanted && ears.length && !source) {
            source = new EventSource(DOTWARE.music)
            source.onmessage = function (m) { misses = 0; var n = m.data.split(",").map(function (v) { return v / 100 }); hear(n.concat(n)) }
            // the sound tap can stop (the sound server started again, say): asks for another a few times
            source.onerror = function () { source.close(); source = null; hear(silent); if (++misses < 5) setTimeout(open, 3000) }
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
    // unplugged or plugged in again: draws less or more often
    function rate(n) {
        if (n === fps) return
        fps = n
        if (told && listener && listener.applyGeneralProperties) try { listener.applyGeneralProperties({ fps: fps }) } catch (e) { console.error(e) }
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
    var held = false, down = null, downX = 0, downY = 0
    function send(el, kind, x, y, bubbles, other) {
        var with_ = { bubbles: bubbles, cancelable: bubbles, composed: true, view: window, clientX: x, clientY: y, screenX: x, screenY: y,
                      movementX: x - lastX, movementY: y - lastY, relatedTarget: other || null,
                      buttons: held ? 1 : 0, detail: kind === "down" || kind === "up" ? 1 : 0 }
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
        if (held && !gone) slide(down, x, "input")
        lastX = x; lastY = y
    }
    // The left button on empty desktop: pressed, let go, and a click if it didn't move off in between
    function press(x, y, on) {
        var gone = x < 0 || y < 0
        if (gone) { x = lastX; y = lastY } else { y = Math.min(y, window.innerHeight - 17); point(x, y) }
        var el = under && under.isConnected ? under : elementAt(x, y) || document.documentElement
        held = on
        if (on) { down = el; downX = x; downY = y; send(el, "down", x, y, true); slide(el, x, "input"); return }
        if (!down) return
        var was = down
        down = null
        send(el, "up", x, y, true)
        slide(was, x, "change")
        if (gone || Math.abs(x - downX) + Math.abs(y - downY) > 10 * (DOTWARE.scale || 1)) return
        while (was && !was.contains(el)) was = was.parentElement
        if (was) was.dispatchEvent(new MouseEvent("click", { bubbles: true, cancelable: true, composed: true, view: window, clientX: x, clientY: y, screenX: x, screenY: y, detail: 1 }))
    }
    // made-up events don't move the browser's own sliders, so that's done here
    function slide(el, x, what) {
        if (!(el instanceof HTMLInputElement) || el.type !== "range" || el.disabled) return
        var r = el.getBoundingClientRect(), a = Number(el.min || 0), b = Number(el.max || 100)
        if (what === "input") Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, "value").set.call(el, a + Math.max(0, Math.min(1, (x - r.left) / r.width)) * (b - a))
        el.dispatchEvent(new Event(what, { bubbles: true }))
    }
    window.dotware = { change: change, fps: rate, point: point, press: press, blank: blank, volume: volume, changed: null, sounds: DOTWARE.sound, sound: function (on) { this.sounds = on }, hear: function (on) { wanted = on; misses = 0; open() } };

    // The song playing (Song.qml sends it): its name, cover, the cover's colours, whether it's paused and how far along it is
    var hearers = {}, said = {}, song = { state: 0 }, Picture = window.Image, picture = 0
    window.wallpaperMediaIntegration = { PLAYBACK_STOPPED: 0, PLAYBACK_PLAYING: 1, PLAYBACK_PAUSED: 2 }
    ;["Status", "Properties", "Thumbnail", "Playback", "Timeline"].forEach(function (kind) {
        window["wallpaperRegisterMedia" + kind + "Listener"] = function (f) { hearers[kind] = f; if (said[kind]) setTimeout(function () { if (hearers[kind] === f) say(kind) }, 0) }
    })
    function say(kind) { if (typeof hearers[kind] === "function") try { hearers[kind](Object.assign({}, said[kind])) } catch (e) { console.error(e) } }
    function news(kind, what) { if (JSON.stringify(said[kind]) !== JSON.stringify(what)) { said[kind] = what; say(kind) } }
    function hex(c) { return "#" + c.map(function (v) { return ("0" + Math.round(v).toString(16)).slice(-2) }).join("") }
    function light(c) { var l = c.map(function (v) { v /= 255; return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4) }); return 0.2126 * l[0] + 0.7152 * l[1] + 0.0722 * l[2] }
    function contrast(a, b) { var x = light(a), y = light(b); return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05) }
    // the three colours there's most of that aren't much alike, and what's readable on the first
    function colours(d) {
        var bins = {}, found = []
        for (var i = 0; i < d.length; i += 4) { var k = (d[i] >> 5) + "," + (d[i + 1] >> 5) + "," + (d[i + 2] >> 5), b = bins[k] || (bins[k] = [0, 0, 0, 0]); b[0] += d[i]; b[1] += d[i + 1]; b[2] += d[i + 2]; b[3]++ }
        Object.keys(bins).map(function (k) { return bins[k] }).sort(function (a, b) { return b[3] - a[3] }).forEach(function (b) {
            var c = [b[0] / b[3], b[1] / b[3], b[2] / b[3]]
            if (found.length < 3 && found.every(function (f) { return Math.abs(f[0] - c[0]) + Math.abs(f[1] - c[1]) + Math.abs(f[2] - c[2]) > 90 })) found.push(c)
        })
        while (found.length < 3) found.push(found[found.length - 1])
        var bw = contrast(found[0], [0, 0, 0]) > contrast(found[0], [255, 255, 255]) ? [0, 0, 0] : [255, 255, 255]
        var text = found.slice(1).filter(function (c) { return contrast(found[0], c) >= 4.5 })[0] || bw
        return { primaryColor: hex(found[0]), secondaryColor: hex(found[1]), tertiaryColor: hex(found[2]), textColor: hex(text), highContrastColor: hex(bw) }
    }
    function cover(from) {
        if (!from && !said.Thumbnail) return              // (nothing to take away: no need to call its colours black)
        var mine = ++picture, none = { thumbnail: "data:image/png;base64,", primaryColor: "#000000", secondaryColor: "#000000", tertiaryColor: "#000000", textColor: "#000000", highContrastColor: "#000000" }
        if (!from) { news("Thumbnail", none); return }
        var img = new Picture()
        img.onload = function () {
            if (mine !== picture) return
            var c = document.createElement("canvas"), k = Math.min(1, 512 / Math.max(img.width, img.height)), g = c.getContext("2d", { willReadFrequently: true })
            c.width = Math.max(1, Math.round(img.width * k)); c.height = Math.max(1, Math.round(img.height * k)); g.drawImage(img, 0, 0, c.width, c.height)
            var whole = c.toDataURL("image/png")
            c.width = c.height = 48; g.drawImage(img, 0, 0, 48, 48)
            news("Thumbnail", Object.assign({ thumbnail: whole }, colours(g.getImageData(0, 0, 48, 48).data)))
        }
        img.onerror = function () { if (mine === picture) news("Thumbnail", none) }
        img.src = from
    }
    function playing(s) {          // null: not told (switched off, or a page that may go online)
        song = s || { state: 0 }
        news("Status", { enabled: !!s })
        news("Properties", { title: song.title || "", artist: song.artist || "", subTitle: "", albumTitle: song.album || "", albumArtist: "", genres: "", contentType: song.state ? "music" : "" })
        news("Playback", { state: song.state })
        news("Timeline", { position: song.position || 0, duration: song.duration || 0 })
    }
    // after a pause: true once it has drawn again (asked until then, see Web.qml)
    var woke = false
    window.dotware.wake = function () { woke = false; raf(function () { raf(function () { raf(function () { woke = true }) }) }) }
    window.dotware.drawn = function () { return woke }
    window.dotware.song = playing; window.dotware.cover = cover
})()

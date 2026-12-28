import QtQuick
import QtQuick.Window
import QtWebEngine
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

// A web page as the wallpaper, Wallpaper Engine's included, or one of its scenes (../code/scene.html plays those). ../code/web.py serves the page's own folder on 127.0.0.1 and
// (unless online is on) has the browser engine refuse everything else; ../code/page.js gives it what Wallpaper Engine would.
Item {
    id: web
    property string page: ""             // the path of its .html, or a scene's scene.pkg
    readonly property bool scene: /\.(pkg|json)$/i.test(page)
    property bool online: false
    property bool sound: false
    property real volume: 1
    property bool hushed: false
    onVolumeChanged: if (view.item && view.item.loaded) view.item.runJavaScript("window.dotware && dotware.volume(" + volume + ")")
    property int fps: 30
    property bool slow: false            // unplugged: at most 15 frames a second, without loading it again
    onSlowChanged: { look.steady = false; rate() }
    function rate() { if (shouldPlay && view.item && view.item.loaded) view.item.runJavaScript("window.dotware && dotware.fps(" + (slow ? Math.min(15, fps) : fps) + ")") }
    property bool shouldPlay: true       // otherwise it stops entirely, showing the last picture
    property bool hearing: false         // music is playing, and it may listen
    property bool mayHear: true          // "move with the beat" is on
    property bool songs: false           // it may know which song is playing
    property int options: 0              // goes up when you change one of the page's settings in Dot Settings
    property point pointer: Qt.point(-1, -1)        // where it is over the desktop, or -1
    property bool held: false             // the left button is down on empty desktop
    property bool failed: false
    // Pages are made for a screen 1920 pixels wide or more, and many run off the sides of less: with display scaling a
    // screen can have less room than that (1440 at 200% here), so the page is then zoomed out to get it. (Scenes size themselves.)
    readonly property real zoom: scene ? 1 : Math.min(1, Math.max(1 / (Screen.devicePixelRatio || 1), Math.max(width, height) / 1920))
    property int cost: -1                // the browser engine's work, in percent of one processor core (-1: not known yet)

    property bool blank: false           // nothing to see: some pages start with every part switched off
    // looks every few seconds until there is something
    Timer {
        interval: 6000; repeat: true; triggeredOnStart: true
        running: !web.scene && web.shouldPlay && !!view.item && view.item.loaded && !web.seen
        onTriggered: view.item.runJavaScript("window.dotware ? dotware.blank() : null", r => { if (r === true) web.blank = true; else if (r === false) { web.blank = false; web.seen = true } })
    }
    property bool seen: false
    readonly property bool ready: !!view.item && view.item.loaded

    // The page's main colours, once, a few seconds after it's there (for an accent that matches the wallpaper). Taken from a
    // small picture of the page itself, kept under it: never drawn in dots, and safe if the page is taken away meanwhile.
    signal coloured(string list)
    property bool looked: false
    Timer { interval: 5000; running: !web.looked && web.shouldPlay && !!view.item && view.item.loaded; onTriggered: { web.looked = true; eye.source = undefined; still.scheduleUpdate() } }
    ShaderEffectSource {
        id: still
        width: 128; height: Math.max(1, Math.round(128 * web.height / Math.max(1, web.width)))
        live: false; sourceItem: view.item
        onScheduledUpdateCompleted: if (web.looked) eye.source = still
    }
    Kirigami.ImageColors {
        id: eye
        onPaletteChanged: if (source === still && palette.length) web.coloured(palette.slice(0, 8).map(c => c.color + "/" + c.ratio.toFixed(3)).join(" "))
    }

    property int port: 0
    property string name: ""
    property string base: ""             // the address of its folder, once the helper answers
    property int tries: 0
    property int crashes: 0
    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }
    function path(u) { return decodeURIComponent(String(u).replace(/^file:\/\//, "")) }
    function get(what, done) {
        var x = new XMLHttpRequest(), from = web.port
        x.onreadystatechange = () => { if (x.readyState === XMLHttpRequest.DONE && from === web.port) done(x.status === 200 ? x.responseText : null) }
        x.open("GET", what); x.send()
    }

    function stop() { dial.stop(); look.stop(); later.stop(); port = 0; web.base = ""; cost = -1; if (helper.running) helper.disconnectSource(helper.running); helper.running = "" }
    // hands the page its settings again, once it's there to hear it
    property bool stale: false
    property int asked: 0
    onOptionsChanged: { stale = true; tell() }
    function tell() {
        if (!stale || base === "" || !shouldPlay || !view.item || !view.item.loaded) return
        stale = false
        var ask = ++asked
        get(base + ".dotware/settings", text => { if (text !== null && view.item && ask === asked) { view.item.runJavaScript("window.dotware && dotware.change(" + text + ")"); seen = false } })
    }
    // tells the page where the pointer is, up to 60 times a second (fewer would leave gaps in trails)
    property point told: Qt.point(-1, -1)
    onPointerChanged: if (!moves.running) point()
    function point() {
        if (pointer === told || !shouldPlay || !view.item || !view.item.loaded) return
        told = pointer; moves.restart()
        view.item.runJavaScript("window.dotware && dotware.point(" + at() + ")")
    }
    function at() { return (pointer.x / zoom).toFixed(1) + "," + (pointer.y / zoom).toFixed(1) }       // in the page's pixels
    onHeldChanged: if (shouldPlay && view.item && view.item.loaded) view.item.runJavaScript("window.dotware && dotware.press(" + at() + "," + held + ")")
    // tells the page which song is playing; the cover only when it's another one, as it's big
    property string coverTold: "-"
    property bool openNow: false         // the page showing may go online: it isn't told, not even while it's on its way out
    onSongsChanged: tellSong()
    function tellSong() {
        if (!shouldPlay || !view.item || !view.item.loaded) return
        var s = songs && !openNow ? song.item : null, c = s ? s.cover : ""
        view.item.runJavaScript("window.dotware && dotware.song(" + JSON.stringify(s ? s.now : null) + ")")
        if (c !== coverTold) { coverTold = c; view.item.runJavaScript("window.dotware && dotware.cover(" + JSON.stringify(c) + ")") }
    }
    Loader { id: song; active: web.songs; source: "Song.qml"; onLoaded: { item.shown = Qt.binding(() => web.shouldPlay); web.tellSong() } }
    Connections { target: song.item; function onChanged() { web.tellSong() } }
    Timer { id: moves; interval: 15; onTriggered: web.point() }
    function start() {
        told = Qt.point(-1, -1); stop(); openNow = online && !scene; stale = false; blank = false; seen = false
        if (page === "") return
        port = 20000 + Math.floor(Math.random() * 12000); name = ""
        for (var i = 0; i < 4; i++) name += Math.floor((1 + Math.random()) * 0x100000000).toString(36)
        helper.running = "export FD_NAME=" + name + " FD_DEAF=" + (mayHear ? "" : "1") + "; exec python3 " + q(path(Qt.resolvedUrl("../code/web.py"))) + " " + port + " " + q(page) + " " + (online ? "online" : "offline")
        helper.connectSource(helper.running)
        tries = 0; dial.start()
    }
    // after a failure, the dots stay until the page is really there
    function retry() { crashes = 0; start() }
    readonly property bool trying: helper.running !== "" || later.running
    onPageChanged: { again.interval = 50; again.restart() }
    // (losing the internet can be the first step of a change to another wallpaper: not a new start just before that one's here)
    onOnlineChanged: { again.interval = online ? 50 : 700; again.restart() }
    onFpsChanged: again.restart()
    onMayHearChanged: again.restart()
    Timer { id: again; interval: 50; onTriggered: { interval = 50; web.retry() } }        // once, however many of these change together
    Component.onDestruction: stop()

    P5Support.DataSource {
        id: helper
        engine: "executable"
        property string running: ""
        onNewData: (cmd, data) => {        // it has quit (2: it won't serve that, so there's no use asking again)
            disconnectSource(cmd)
            if (cmd !== running) return
            running = ""
            if (++web.crashes > 3 || data["exit code"] === 2) { web.stop(); web.failed = true } else { web.stop(); later.start() }
        }
    }
    Timer { id: later; interval: 1500; onTriggered: web.start() }
    // the helper needs a moment
    Timer {
        id: dial
        interval: 200; repeat: true
        onTriggered: {
            if (++web.tries > 40) { web.stop(); web.failed = true; return }
            var at = "http://127.0.0.1:" + web.port + "/" + web.name + "/"
            web.get(at + ".dotware/ready", text => {
                if (text === null || web.base !== "") return
                dial.stop()
                var r = JSON.parse(text)
                view.code = "var DOTWARE = " + JSON.stringify({ online: web.online && !web.scene, scale: 1 / web.zoom, fps: web.slow ? Math.min(15, web.fps) : web.fps, sound: web.sound, volume: web.volume, settings: r.settings, music: at + ".dotware/music" }) + ";\n" + r.code
                view.first = at + r.page; web.base = at; look.used = -1; look.start()
            })
        }
    }
    // says we're still here, and finds out what the page costs (once it has settled, then now and then)
    Timer {
        id: look
        property real used: -1
        property real at: 0
        interval: 20000; repeat: true
        onTriggered: web.get(web.base + ".dotware/here", text => {
            if (text === null) return
            var now = Date.now(), u = Number(text)
            // stopped pages cost nothing, which isn't what we want to know (and the cost shown is at your own frame rate)
            if (used >= 0 && web.shouldPlay && !web.slow && steady && now - at < 30000) web.cost = Math.round((u - used) * 100000 / (now - at))
            used = u; at = now; steady = web.shouldPlay
        })
        property bool steady: false
    }
    onShouldPlayChanged: {
        if (!shouldPlay && held && view.item && view.item.loaded) view.item.runJavaScript("window.dotware && dotware.press(-1,-1,false)")      // let go, or it would stay pressed
        look.steady = false; if (view.item) shouldPlay ? view.wake() : view.rest() }

    Loader {
        id: view
        anchors.fill: parent
        property string first: ""
        property string code: ""
        active: web.base !== ""
        // Stopping: a picture of the page takes its place, and then the engine stops it completely (which it only does
        // for a page that isn't shown). The picture is a ShaderEffectSource and not grabToImage(), which crashes Plasma when
        // the page is taken away before it's done.
        function rest() {
            if (!item.loaded) return                 // it stops once it has something to show
            giveUp.restart(); awake.stop()
            picture.visible = true; picture.scheduleUpdate()
        }
        function freeze() { giveUp.stop(); if (item && !web.shouldPlay) { item.visible = false; item.lifecycleState = WebEngineView.LifecycleState.Frozen } }
        function wake() { giveUp.stop(); item.lifecycleState = WebEngineView.LifecycleState.Active; item.visible = true; item.runJavaScript("window.dotware && dotware.wake()"); awake.asked = 0; awake.restart(); web.volumeChanged(); web.rate(); web.tellSong(); web.tell(); web.point() }
        Timer { id: giveUp; interval: 1500; onTriggered: view.freeze() }       // behind a window there may be no picture to take
        // the picture goes once the page is drawing again, or after 0.4 s
        Timer {
            id: awake
            property int asked: 0
            interval: 25; repeat: true
            onTriggered: {
                if (!web.shouldPlay || !view.item) { stop(); return }
                if (++asked >= 16) { stop(); picture.visible = false; return }
                view.item.runJavaScript("!!window.dotware && dotware.drawn()", r => { if (r === true && awake.running && web.shouldPlay) { awake.stop(); picture.visible = false } })
            }
        }
        Timer { id: settled; interval: 1500; onTriggered: if (view.item) { view.item.loaded = true; web.failed = false; web.volumeChanged(); if (!web.shouldPlay) view.rest(); web.rate(); web.coverTold = "-"; web.tellSong(); web.tell(); web.point() } }
        onActiveChanged: { web.looked = false; picture.visible = false; settled.stop(); giveUp.stop(); awake.stop() }
        sourceComponent: WebEngineView {
            id: engine
            property bool loaded: false
            anchors.fill: parent
            enabled: false                           // clicks are the desktop's
            backgroundColor: "black"
            zoomFactor: web.zoom
            audioMuted: !web.sound || !web.shouldPlay || web.hushed
            profile: WebEngineProfile { offTheRecord: true }       // keeps nothing
            settings.localContentCanAccessFileUrls: false; settings.localContentCanAccessRemoteUrls: false
            settings.playbackRequiresUserGesture: false; settings.showScrollBars: false; settings.errorPageEnabled: false
            settings.javascriptCanAccessClipboard: false; settings.javascriptCanOpenWindows: false; settings.pluginsEnabled: false
            settings.webRTCPublicInterfacesOnly: true
            Component.onCompleted: {
                var s = WebEngine.script()
                s.name = "dotware"; s.sourceCode = view.code; s.injectionPoint = WebEngineScript.DocumentCreation; s.worldId = WebEngineScript.MainWorld; s.runsOnSubFrames = true
                userScripts.collection = [s]
                url = view.first
            }
            readonly property bool hears: web.hearing && web.shouldPlay && loaded
            readonly property bool sounds: web.sound
            onSoundsChanged: if (web.scene) runJavaScript("window.dotware && dotware.sound(" + sounds + ")")
            // a scene says when it's there, or can't be shown
            onTitleChanged: if (web.scene) { if (title === "dotware-ready") settled.restart(); else if (title === "dotware-again") again.restart(); else if (title === "dotware-failed") { web.stop(); web.failed = true } }
            onJavaScriptConsoleMessage: {}           // some never stop talking, and it would all go in the system log
            onHearsChanged: runJavaScript("window.dotware && dotware.hear(" + hears + ")")
            onLoadingChanged: i => {
                if (i.status === WebEngineView.LoadSucceededStatus) { zoomFactor = Qt.binding(() => web.zoom); if (!web.scene) settled.restart() }
                else if (i.status === WebEngineView.LoadFailedStatus && !loaded) { web.stop(); web.failed = true }
            }
            // the page may not go anywhere else, or ask you things
            onNavigationRequested: r => { if (r.isMainFrame !== false && String(r.url).indexOf(web.base) !== 0) r.reject() }
            onJavaScriptDialogRequested: r => { r.accepted = true; r.dialogReject() }
            onContextMenuRequested: r => { r.accepted = true }
            onFileDialogRequested: r => { r.accepted = true; r.dialogReject() }
            onColorDialogRequested: r => { r.accepted = true; r.dialogReject() }
            onAuthenticationDialogRequested: r => { r.accepted = true; r.dialogReject() }
            onRenderProcessTerminated: { if (++web.crashes > 3) { web.stop(); web.failed = true } else { web.stop(); later.start() } }
        }
    }
    // a scene that never says it's there, nor that it failed, would leave the desktop black
    Timer { interval: 45000; running: web.scene && view.active && !(view.item && view.item.loaded); onTriggered: { web.stop(); web.failed = true } }
    ShaderEffectSource {
        id: picture
        anchors.fill: parent
        visible: false; live: false; sourceItem: view.item
        onScheduledUpdateCompleted: if (!web.shouldPlay) view.freeze()
    }
}

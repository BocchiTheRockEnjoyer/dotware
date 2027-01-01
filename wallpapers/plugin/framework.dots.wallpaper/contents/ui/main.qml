import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import "shared" as Shared

WallpaperItem {
    id: root
    readonly property var cfg: root.configuration
    // Colours come from the colour scheme, so light/dark mode and the accent follow by themselves
    Item { id: scheme; Kirigami.Theme.inherit: false; Kirigami.Theme.colorSet: Kirigami.Theme.Window
        readonly property color accent: Kirigami.Theme.highlightColor
        readonly property color bg: Kirigami.Theme.backgroundColor }
    // (the patterns that show a place stay dark: in light mode they'd look like negatives)
    readonly property bool place: !root.video && ["houses", "riverwalk", "reef", "deepsea", "lake", "train"].indexOf(root.pattern) >= 0
    readonly property bool light: root.cfg.FollowMode && !root.place && 0.299 * scheme.bg.r + 0.587 * scheme.bg.g + 0.114 * scheme.bg.b > 0.5
    property real mode: light ? 1 : 0
    Behavior on mode { NumberAnimation { duration: 450; easing.type: Easing.InOutSine } }
    function mix(a, b, t) { a = Qt.color(a); b = Qt.color(b); return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1) }
    accentColor: scheme.accent
    // My video, a web page or a scene, in place of the dots. If it can't be shown (the file has gone, or Qt Multimedia or Qt
    // WebEngine isn't there) the dots come back, and Dot Settings says so.
    // What's showing ("now") follows the settings ("want"). For another video, page or scene it waits a frame, so that a still
    // of the old one can be taken first (Turn.qml).
    readonly property var want: ({ scene: root.cfg.ShowScene && root.cfg.Scene !== "", web: root.cfg.ShowWeb && root.cfg.Web !== "", video: root.cfg.ShowVideo && root.cfg.Video !== "",
        Scene: root.cfg.Scene, Web: root.cfg.Web, Video: root.cfg.Video, VideoLook: root.cfg.VideoLook, VideoColour: root.cfg.VideoColour, VideoDots: root.cfg.VideoDots, VideoMove: root.cfg.VideoMove,
        VideoFit: root.cfg.VideoFit, VideoKeep: root.cfg.VideoKeep, Brightness: root.cfg.Brightness, Speed: root.cfg.Speed, Volume: root.cfg.Volume, VideoFrom: root.cfg.VideoFrom, VideoTo: root.cfg.VideoTo,
        Contrast: root.cfg.Contrast, Saturation: root.cfg.Saturation, Warmth: root.cfg.Warmth, Blur: root.cfg.Blur })
    property var now: want
    property bool gap: false             // for a moment nothing is loaded, so the old one is gone before the new one starts
    function thing(w) { return w.scene ? "s" + w.Scene : w.web ? "w" + w.Web : w.video ? "v" + w.Video : "" }
    readonly property bool scene: now.scene
    readonly property bool web: scene || now.web     // (a scene is played by a web page)
    readonly property bool wantVideo: web || now.video
    onWantChanged: Qt.callLater(root.follow)      // once, when all of a change has been written
    function follow() {
        var still = turn.item
        if (still && !still.taken) return         // it takes the latest once it has its picture
        if (thing(want) === thing(now)) { now = want; return }
        // not when there's nothing to see, or with animations set to instant
        if (!root.cfg.Smooth || Kirigami.Units.longDuration <= 1 || !root.visible || root.width <= 0 || root.gaming || root.away || (cover.item && cover.item.covered)) { turn.active = false; now = want; return }
        if (still && still.revealing) turn.active = false        // half way: on from the one that was coming in
        if (turn.item) { swap(); turn.item.wait() } else turn.active = true
    }
    function swap() { gap = true; now = want; gap = false }
    readonly property bool arrived: !gap && (!video || !!(film.item && film.item.ready))
    readonly property bool noVideo: wantVideo && !video
    // Looked at again and again, and stamped with the time: Plasma only saves a value that differs from the last one it saved, and
    // Dot Settings empties this behind its back, so a second broken file in a row would go unsaid
    Timer {
        interval: 2000; repeat: true; running: (root.wantVideo || root.cfg.VideoError !== "") && !turn.active
        onTriggered: if (root.noVideo !== (root.cfg.VideoError !== "")) root.note("VideoError", root.noVideo ? "failed " + Date.now() : "")
    }
    // for Dot Settings, which reads it from the settings file
    function note(key, value) { root.configuration[key] = value; root.configuration.writeConfig() }
    readonly property int webCost: film.item ? film.item.cost : -1
    onWebCostChanged: if (webCost >= 0 && (root.cfg.WebCost < 0 || Math.abs(webCost - root.cfg.WebCost) >= 5)) note("WebCost", webCost)
    readonly property bool webBlank: !!film.item && film.item.blank
    // (the other value first: Dot Settings empties this too, and a second empty page in a row would go unsaid, as above)
    onWebBlankChanged: if (webBlank !== root.cfg.WebBlank) { note("WebBlank", !webBlank); note("WebBlank", webBlank) }
    readonly property bool webSeen: !!film.item && film.item.seen          // there is something: also when it said otherwise last time
    onWebSeenChanged: if (webSeen && root.cfg.WebBlank) note("WebBlank", false)
    Loader {
        id: there
        active: root.wantVideo; source: "FileThere.qml"
        onLoaded: item.file = Qt.binding(() => root.scene ? root.now.Scene : root.web ? root.now.Web : root.now.Video)
    }
    readonly property bool gone: !!(there.item && there.item.gone)
    Connections { target: there.item; function onBack() { again.tries = 0; if (film.item) film.item.retry() } }
    readonly property bool video: wantVideo && !gone && film.status !== Loader.Error && !(film.item && film.item.failed)
    readonly property bool lettered: root.now.VideoLook === "letters"
    readonly property bool dottedVideo: lettered || root.now.VideoLook === "dots"
    // a path as a link: a # or % in a file's name would otherwise cut it short
    function link(p) { return p.indexOf("file:") === 0 ? p : "file://" + p.split("/").map(encodeURIComponent).join("/") }
    // For desktop widgets that follow the dive (the lyrics board): how much of the disc shows, 0..1, or -1 when this
    // isn't the Black hole → Disc pattern. They find it by looking for this name on the desktop.
    readonly property real fdDisc: dots.diving ? dots.sand : -1
    readonly property real fdHorizon: dots.diving ? dots.aim.y / dots.gh : 0.68     // the disc's horizon, 0 top .. 1 bottom
    // How many Dot Board Lyrics widgets are on this desktop (they count themselves in). While there's one, the
    // wallpaper leaves its own lyrics out, so they don't show twice.
    property int fdLyricsBoards: 0

    Loader {
        id: cover
        active: root.cfg.PauseCovered || root.cfg.HearMusic || root.cfg.PauseGame || root.greets
        source: "Covered.qml"
        onLoaded: {
            item.screen = Qt.binding(() => Qt.rect(Screen.virtualX, Screen.virtualY, Screen.width, Screen.height))
            item.games = Qt.binding(() => root.cfg.PauseGame)
        }
    }
    // Sound from one screen at a time: of those with sound on and playing, the leftmost (then the top) one
    readonly property bool wantsSound: video && (root.web ? root.cfg.WebSound : root.cfg.VideoSound && !/\.(gif|webp|png|jpe?g|bmp|avif|jxl)$/i.test(now.Video)) && !!film.item && film.item.playing
    readonly property real soundRank: Screen.virtualX * 100000 + Screen.virtualY + (behind ? 1e12 : 0)
    // no sound from behind windows or a game, not even for the moment it plays while you swipe past
    readonly property bool behind: !!cover.item && ((root.cfg.PauseCovered && cover.item.shut) || cover.item.gameOn)
    // nor over another program's sound, on any screen
    Loader { id: others; active: root.cfg.SoundYields && root.wantVideo && (root.web ? root.cfg.WebSound : root.cfg.VideoSound); source: "OtherSound.qml" }
    readonly property bool hushed: behind || !!(others.item && others.item.playing)
    Connections { target: Shared.Screens; function onPlugged() { if (Shared.Screens.all[0] === root) fill.restart() } }
    // a screen never seen before gets this wallpaper, rather than KDE's own (framework-dots-settings screens fill)
    Loader { id: helper; active: false; source: "Fill.qml" }
    Timer { id: fill; interval: 4000; onTriggered: { helper.active = true; helper.item.run() } }
    // a game full screen, on whichever screen: rest, so it gets the power
    readonly property bool gaming: !!(cover.item && cover.item.game)
    // on battery: what's showing either stops, or (a web page or scene) draws fewer frames
    // (a still picture is drawn once: nothing to stop)
    readonly property bool calm: root.video && !root.web && !!film.item && film.item.still && !film.item.alive
    readonly property bool pauses: root.calm ? false : root.wantVideo ? (root.web ? root.cfg.WebPauseBattery : root.cfg.VideoPauseBattery) : root.cfg.PauseBattery
    Loader { id: power; active: root.pauses || (root.web && root.cfg.WebSlowBattery); source: "Battery.qml" }
    readonly property bool onBattery: !!(power.item && power.item.onBattery)
    Loader { id: sky; active: (root.cfg.ShowWeather || root.scenery && root.cfg.SceneWeather === "real") && !root.video; source: "Weather.qml" }
    // Follow the day (Day.qml): warmer and softer at dawn and dusk, dimmer and cooler at night, for whatever is in dots of the accent.
    // The accent itself moves a little, its brightest dots more.
    readonly property bool accented: !root.video || (root.dottedVideo && root.now.VideoColour !== "own")
    // (also while paused on battery: another colour is one frame a minute)
    Loader { id: day; active: root.cfg.FollowDay || root.outside || root.scenery && root.cfg.SceneSeason === "real"; source: "Day.qml"; onLoaded: item.playing = Qt.binding(() => root.seen && root.accented) }
    readonly property bool outside: !root.video && (["houses", "riverwalk"].indexOf(root.pattern) >= 0 || root.scenery) && root.cfg.SceneTime !== "night"       // a pattern that has the real day
    // Patterns with seasons and weather of their own (and their own rain and snow: the usual ones stay away). The real season and
    // weather come from what's already on this computer (Day.qml, Weather.qml)
    readonly property bool scenery: !root.video && dots.scenery
    readonly property real glow: root.cfg.FollowDay && accented && day.item ? day.item.glow : 0
    readonly property real night: root.cfg.FollowDay && accented && day.item ? day.item.night : 0
    readonly property real daylight: (1 - 0.14 * glow) * (1 - 0.25 * night)
    readonly property color dayAccent: glow + night > 0 ? mix(mix(scheme.accent, mix("#ffb054", "#c87a10", mode), 0.18 * glow), mix("#6f8cff", "#3a4f9a", mode), 0.15 * night) : scheme.accent
    readonly property color dayHot: {
        var tan = 0.35 + 0.65 * (0.5 + 0.5 * (scheme.accent.r - scheme.accent.b))      // less for a blue, which amber would turn grey
        var hot = mix(mix(scheme.accent, "white", 0.38), mix(scheme.accent, "black", 0.3), mode)
        return glow + night > 0 ? mix(mix(hot, mix("#ffe2ac", "#a85a00", mode), (0.55 - 0.15 * mode) * tan * glow), mix("#b4c6ff", "#34488c", mode), 0.28 * night) : hot
    }
    readonly property string chosen: ["swirl", "dunes", "dive", "jet", "life", "rain", "stars", "waves", "houses", "riverwalk", "reef", "deepsea", "lake", "train"].indexOf(root.cfg.Pattern) >= 0 ? root.cfg.Pattern : "blackhole"
    // Auto: a tall (portrait) screen shows the jet, whatever is picked for the wide ones
    readonly property bool tall: root.height > root.width * 1.05
    readonly property string pattern: root.cfg.AutoTall && tall ? "jet" : chosen
    // what moves with the music: some of the patterns, and a still picture in dots that's set to
    readonly property bool musicPicture: video && !web && now.VideoMove === "music" && !!film.item && film.item.alive
    readonly property bool musical: video ? musicPicture : pattern !== "blackhole" && pattern !== "swirl"
    Loader { id: musicWatch; active: root.web || root.musical; source: "Music.qml" }
    // Hearing the music (dunes, and the disc once the dive is wanted): only while it plays and at least half of the desktop can be seen, so the sound
    // tap is off whenever you're working in windows. Otherwise the dunes do what they always do with music.
    readonly property bool hearing: root.cfg.HearMusic && root.musical && (root.video ? film.item.playing : root.pattern !== "dive" || dots.diveWant) && root.visible && !!(musicWatch.item && musicWatch.item.playing)
        && (!cover.item || cover.item.seen >= 0.5) && !root.gaming && !(root.pauses && root.onBattery) && !root.away
    Loader { id: ears; active: root.cfg.HearMusic && root.musical; source: "Audio.qml"; onLoaded: item.listening = Qt.binding(() => root.hearing) }
    Connections { target: ears.item; function onHit(strength) { if (!root.video) dots.burst(strength); else if (film.item) film.item.beat(strength) } }
    // The pointer. On Plasma's desktop the icon and widget layers sit above the wallpaper and take mouse presses, and Qt
    // then sends hover to nothing underneath them, so the wallpaper never hears the pointer by itself. Two small helpers
    // fix that:
    // - a catcher in the icon layer (inside its topmost full-size item, the scroll-wheel catcher), or at the bottom of the
    //   widget layer when there is no icon layer, which hears the pointer where no widget wants it and lets it through to
    //   the icons, so they still light up, and
    // - a listener on the window's root, which hears the pointer over widgets.
    // Widgets still get their hover first, and neither helper takes clicks. They don't live inside the wallpaper, so
    // they're made here and removed again with it.
    Component { id: listenerComp; HoverHandler { blocking: false } }
    property var catcher: null
    property var listener: null
    property Item listenerIn: null
    // Clicks for web pages: a handler on top that only watches (the desktop still gets them for its menu, icons and widgets)
    property Item presser: null
    property bool held: false             // the left button is down on empty desktop
    property var pressAt: null
    Component {
        id: presserComp
        Item { anchors.fill: parent; z: 1e6; PointHandler { onActiveChanged: {
            if (active) { root.pressAt = Qt.point(point.position.x, point.position.y); Qt.callLater(root.grab) }
            else { root.grab(); root.held = false }
        } } }
    }
    // decided once the desktop has had the press too: only then does it know whether there's an icon under it
    function grab() { if (!pressAt) return; var at = pressAt; pressAt = null; held = bare(at) }
    // Who gets it: web pages, scenes, and the fish in the Reef and Deep sea. (The other dots' reaction to it is switched off for now.)
    readonly property bool pointerFeature: !root.video && ["reef", "deepsea"].indexOf(root.pattern) >= 0
    readonly property Item desktopRoot: (root.web ? root.video : pointerFeature) && root.cfg.ReactPointer ? root.Window.contentItem : null
    function findItem(it, name, depth) {
        if (!it || depth > 8) return null
        var k = it.children || []
        for (var i = 0; i < k.length; i++) {
            if (k[i] === root) continue
            if (String(k[i]).indexOf(name) === 0) return k[i]
            var f = findItem(k[i], name, depth + 1); if (f) return f
        }
        return null
    }
    function catcherSpot() {
        var icons = findItem(root.parent, "FolderViewLayerLoader", 0)
        return (icons && findItem(icons, "MouseEventListener", 0)) || (!icons && findItem(root.parent, "AppletsLayout", 0)) || null
    }
    // not on an icon or a widget, nor while you're arranging widgets
    function bare(at) {
        var view = findItem(root.parent, "FolderView_QMLTYPE", 0), layout = findItem(root.parent, "AppletsLayout", 0), on = layout ? layout.children : []
        if ((view && view.hoveredItem) || (Plasmoid.containment && Plasmoid.containment.corona && Plasmoid.containment.corona.editMode)) return false
        for (var i = 0; i < on.length; i++)
            if (on[i].visible && String(on[i]).indexOf("FolderViewLayerLoader") !== 0 && on[i].contains(on[i].mapFromItem(desktopRoot, at.x, at.y))) return false
        return true
    }
    function drop() { if (catcher) catcher.destroy(); if (listener) listener.destroy(); if (presser) presser.destroy(); catcher = null; listener = null; presser = null; listenerIn = null; held = false }
    function relisten() {
        if (!desktopRoot) { drop(); return }
        if (listenerIn !== desktopRoot) {
            if (listener) listener.destroy(); if (presser) presser.destroy()
            listener = listenerComp.createObject(desktopRoot); presser = presserComp.createObject(desktopRoot); listenerIn = desktopRoot
        }
        if (!catcher) { var spot = catcherSpot(); if (spot) catcher = listenerComp.createObject(spot) }
    }
    onDesktopRootChanged: relisten()
    Component.onCompleted: { now = want; relisten(); Shared.Screens.add(root); if (Shared.Screens.all[0] === root) fill.start() }
    Component.onDestruction: { drop(); Shared.Screens.remove(root) }
    // the layers can turn up after the wallpaper, or be rebuilt (taking the catcher with them): look again
    Timer { interval: 3000; repeat: true; running: !!root.desktopRoot && !root.catcher; onTriggered: root.relisten() }
    // over bare desktop the catcher knows where the pointer is; over a widget, the listener does
    readonly property bool onBare: !!catcher && catcher.hovered
    readonly property bool onWidget: !!listener && listener.hovered
    readonly property bool hovering: (onBare || onWidget || edge.containsMouse) && root.visible
    readonly property point pointer: !hovering ? Qt.point(-1e5, -1e5)
        : onBare ? root.mapFromItem(catcher.parent, catcher.point.position.x, catcher.point.position.y)
        : edge.containsMouse ? Qt.point(edge.mouseX, edge.mouseY)
        : root.mapFromItem(listenerIn, listener.point.position.x, listener.point.position.y)

    readonly property bool seen: root.visible && !(root.cfg.PauseCovered && cover.item && cover.item.covered) && !root.gaming && !root.away
    readonly property bool awake: seen && !(root.pauses && root.onBattery)
    // behind the lock screen (in Plasma itself: the lock screen can have this wallpaper too, and there it moves)
    readonly property bool away: Qt.application.name === "plasmashell" && !!(lock.item && lock.item.locked)

    // a video on a drive that wasn't ready at login: look again for a few minutes
    Timer {
        id: again
        property int tries: 0
        interval: 15000; repeat: true; running: root.wantVideo && !root.video && !root.gone && film.status === Loader.Ready && !film.item.trying && tries < 20
        onTriggered: { tries++; film.item.retry() }
    }
    Timer { interval: 600000; running: root.video; onTriggered: again.tries = 0 }
    readonly property string showing: thing(now)
    onShowingChanged: again.tries = 0
    Loader { id: lock; source: "Lock.qml"; onStatusChanged: if (status === Loader.Error && String(source).endsWith("Lock.qml")) source = "LockAsk.qml" }        // always: a video can start while the screen is locked
    // shuffle "when the video ends" (ShuffleEnd is its minimum in minutes, 0 when off; not on the lock screen). A video that
    // can't be played counts as a page does, so that shuffle doesn't stop at it.
    Loader {
        id: ends
        active: root.cfg.ShuffleEnd > 0 && root.wantVideo && Qt.application.name === "plasmashell"; source: "ShuffleEnd.qml"
        onLoaded: {
            item.minimum = Qt.binding(() => root.cfg.ShuffleEnd)
            item.screen = Qt.binding(() => Qt.point(Screen.virtualX, Screen.virtualY))
            item.endless = Qt.binding(() => root.web || !root.video || !!(film.item && film.item.endless))
            item.playing = Qt.binding(() => root.video ? !!(film.item && film.item.playing) : root.noVideo && root.awake)
            item.file = Qt.binding(() => root.showing.slice(1).replace(/^file:\/\//, ""))
        }
    }
    Connections { target: film.item; function onEnding() { if (ends.item) ends.item.ended() } }
    // The clock in the dots and Welcome back (Over.qml), for whatever is in dots. On the desktop only: the lock screen can have this
    // wallpaper too, and stays as it is.
    readonly property bool dotted: Qt.application.name === "plasmashell" && (!video || dottedVideo && !lettered)
    readonly property bool filmed: video && !!film.item
    readonly property bool greets: root.cfg.Welcome && dotted
    onDottedChanged: if (!dotted) greeting = ringing = partying = charging = false      // whatever was going on went with the dots
    property bool greeting: false
    Connections {
        target: lock.item
        // (Plasma 6.3 says it seconds later, LockAsk.qml: too late to start hiding the wallpaper)
        function onLockedChanged() { if (lock.item.prompt !== true) return; if (lock.item.locked) root.getReady(); else Qt.callLater(root.greet) }
    }
    readonly property bool canGreet: greets && Kirigami.Units.longDuration > 1 && !turn.active && !!cover.item && !cover.item.shut && !cover.item.gameOn && (!video || arrived)
    function getReady() { if (canGreet && !(pauses && onBattery)) { greeting = true; if (overs.item) overs.item.wait() } }
    // whatever happens, the wallpaper is back soon after the lock screen has gone
    Timer { interval: 1500; running: !root.away && !!overs.item && overs.item.waiting; onTriggered: { overs.item.skip(); root.greeting = false } }
    function greet() {
        if (!canGreet || !awake) { if (overs.item) overs.item.skip(); greeting = false; return }
        greeting = true
        if (overs.item) overs.item.welcome()
        if (!overs.item || !overs.item.busy) greeting = false
    }
    // Dot Search opened on this screen (shared/Ring.qml): a ripple runs out from its box
    property bool ringing: false
    function ring(x, y, box) {
        if (x !== Screen.virtualX || y !== Screen.virtualY || !dotted || !awake || Kirigami.Units.longDuration <= 1 || turn.active || (cover.item && (cover.item.covered || cover.item.gameOn)) || (video && !arrived)) return false
        ringing = true
        if (overs.item) overs.item.ring(Qt.rect(box.x / root.width, box.y / root.height, box.width / root.width, box.height / root.height))
        return true
    }
    function unring() { if (ringing && overs.item) overs.item.unring() }
    // Fireworks: at New Year, when a countdown ends (shared/Party.qml), or to try them (Dot Settings sets "Show")
    readonly property bool free: dotted && awake && Kirigami.Units.longDuration > 1 && !turn.active && !greeting && !(cover.item && (cover.item.shut || cover.item.gameOn)) && (!video || arrived)
    property bool partying: false
    function party(year, length) { if (!free) return false; partying = true; return !!overs.item && overs.item.party(year, length) }
    Timer {
        // On the stroke of midnight, or else the first time the desktop is seen on New Year's Day. (Never more than ten minutes away: a timer
        // stands still while the computer sleeps)
        property real skew: 0
        interval: 1500; repeat: true; running: root.cfg.Party && root.dotted
        onTriggered: {
            var now = new Date(Date.now() + skew), y = now.getFullYear(), late = now - new Date(y, 0, 1)
            if (late < 86400000 && root.cfg.PartyYear < y) { if (root.party(y, late < 60000 ? 60 : 24)) root.note("PartyYear", y); interval = 3000 }
            else interval = Math.max(20, Math.min(600000, new Date(y + 1, 0, 1) - now))
        }
    }
    // The charger plugged in: the dots show how full the battery is
    property bool charging: false
    function charge(percent) { if (!free || percent < 0) return false; charging = true; return !!overs.item && overs.item.charge(percent, root.cfg.ChargeLook === "surprise" ? Shared.Screens.surpriseCharge() : root.cfg.ChargeLook) }
    Loader { id: plug; active: root.cfg.Charging && root.dotted; source: "Plug.qml" }
    Connections { target: plug.item; function onPlugged() { Qt.callLater(() => { if (plug.item) root.charge(plug.item.percent) }) } }      // (in a moment: a wallpaper that pauses on battery has to wake up first)
    readonly property string show: root.cfg.Show        // "fireworks" or "charging", and when that was asked
    onShowChanged: {
        var s = show.split(" ")
        if (Math.abs(Date.now() / 1000 - Number(s[1])) > 15) return
        if (s[0] === "fireworks") party(new Date(Date.now() + 86400000 * 20).getFullYear(), 14)
        else if (s[0] === "charging") charge(plug.item && plug.item.percent >= 0 ? plug.item.percent : 80)
    }
    Loader {
        id: overs
        active: root.dotted && (root.cfg.DotClock || root.greeting || root.ringing || root.partying || root.charging); source: "Over.qml"
        onLoaded: {
            item.gw = Qt.binding(() => root.filmed ? film.item.gw : dots.gw); item.gh = Qt.binding(() => root.filmed ? film.item.gh : dots.gh)
            item.picture = Qt.binding(() => root.filmed ? film.item.picture : dots.picture); item.filmic = Qt.binding(() => root.filmed)
            item.lightness = Qt.binding(() => root.mode)
            item.fps = Qt.binding(() => dots.fps); item.driven = Qt.binding(() => dots.running && dots.visible)
            item.shown = Qt.binding(() => root.seen); item.moves = Qt.binding(() => root.awake && Kirigami.Units.longDuration > 1)
            item.hours = Qt.binding(() => root.cfg.DotClockHours); item.place = Qt.binding(() => root.clockPlace); item.size = Qt.binding(() => root.cfg.DotClockSize)
            item.style = Qt.binding(() => root.cfg.DotClockStyle); item.clock = Qt.binding(() => root.cfg.DotClock)
        }
    }
    Connections { target: overs.item; function onComeChanged() { if (overs.item.come >= 1) Qt.callLater(() => { if (!overs.item || overs.item.come >= 1) root.greeting = false }) }      // (locked again meanwhile: they wait once more)
        function onPartyingChanged() { if (!overs.item.partying) Qt.callLater(() => { if (!overs.item || !overs.item.partying) root.partying = false }) }
        function onChargingChanged() { if (!overs.item.charging) Qt.callLater(() => { if (!overs.item || !overs.item.charging) root.charging = false }) }
        function onRungChanged() { if (!overs.item.rung) Qt.callLater(() => { if (!overs.item || !overs.item.rung) root.ringing = false }) } }
    readonly property Item over: overs.item && overs.item.active ? overs.item.map : null
    Item {
    id: stage            // the wallpaper itself, without the lyrics: what a still is taken of
    anchors.fill: parent
    Loader {
        id: film
        anchors.fill: parent
        active: root.wantVideo && !root.gap; opacity: root.video ? 1 : 0        // not visible: false, or a scene being tried again never gets to draw
        source: "Video.qml"
        onLoaded: {
            item.coloured.connect(list => root.note("Seen", list + "|" + item.page))      // for framework-dots-wallaccent
            item.file = Qt.binding(() => root.web ? "" : root.link(root.now.Video))
            item.from = Qt.binding(() => root.now.VideoFrom); item.to = Qt.binding(() => root.now.VideoTo)
            item.playing = Qt.binding(() => root.video && root.awake && !(lock.item && lock.item.locked))
            item.web = Qt.binding(() => root.web)
            item.page = Qt.binding(() => root.scene ? root.now.Scene : root.web ? root.now.Web : "")
            item.options = Qt.binding(() => root.cfg.WebOptions)
            item.pointer = Qt.binding(() => root.web && root.cfg.ReactPointer && root.hovering ? root.pointer : Qt.point(-1, -1))
            item.held = Qt.binding(() => root.web && root.held)
            item.online = Qt.binding(() => root.cfg.WebOnline && !root.scene && root.thing(root.want) === root.thing(root.now))      // never the page on its way out
            item.fps = Qt.binding(() => Math.max(10, Math.min(60, root.cfg.WebFps)))
            item.songs = Qt.binding(() => root.web && root.cfg.WebSong && (root.scene || !root.cfg.WebOnline))     // never a page that can go online
            item.slow = Qt.binding(() => root.web && root.cfg.WebSlowBattery && !root.cfg.WebPauseBattery && root.onBattery)
            item.hearing = Qt.binding(() => root.web && root.cfg.HearMusic && !!(musicWatch.item && musicWatch.item.playing) && (!cover.item || cover.item.seen >= 0.5) && !root.gaming)
            item.mayHear = Qt.binding(() => root.cfg.HearMusic)
            item.sound = Qt.binding(() => root.wantsSound && Shared.Screens.sounds === root && !(turn.item && !turn.item.taken))
            item.volume = Qt.binding(() => Math.max(0, Math.min(100, root.now.Volume)) / 100)
            item.hushed = Qt.binding(() => root.hushed)
            item.level = Qt.binding(() => root.cfg.VideoLevel)
            item.rate = Qt.binding(() => root.now.Speed / 100)
            item.gain = Qt.binding(() => root.now.Brightness / 100 * root.daylight)
            item.contrast = Qt.binding(() => root.now.Contrast / 100)
            item.saturation = Qt.binding(() => root.now.Saturation / 100)
            item.warmth = Qt.binding(() => root.now.Warmth / 100)
            item.blur = Qt.binding(() => root.now.Blur / 100)
            item.dotted = Qt.binding(() => root.dottedVideo)
            item.letters = Qt.binding(() => root.lettered)
            item.move = Qt.binding(() => root.now.VideoMove)
            item.moveFps = Qt.binding(() => Math.max(10, Math.min(60, root.cfg.Fps)))
            item.heard = Qt.binding(() => root.musicPicture && !!(ears.item && ears.item.live))
            item.loud = Qt.binding(() => root.musicPicture && ears.item ? ears.item.level : 0)
            item.bass = Qt.binding(() => root.musicPicture && ears.item ? ears.item.bass : 0)
            item.own = Qt.binding(() => root.now.VideoColour === "own")
            item.accent = Qt.binding(() => root.dayAccent)
            item.fit = Qt.binding(() => root.now.VideoFit)
            item.keep = Qt.binding(() => root.now.VideoKeep)
            item.hotColor = Qt.binding(() => dots.hotColor)
            item.background = Qt.binding(() => dots.background)
            item.lightness = Qt.binding(() => root.mode)
            item.across = Qt.binding(() => (root.lettered ? { low: 100, normal: 150, high: 210, highest: 280 } : { low: 140, normal: 224, high: 340, highest: 480 })[root.now.VideoDots] || (root.lettered ? 150 : 224))
            item.over = Qt.binding(() => root.over)
            item.quiet = Qt.binding(() => !!(words.item && words.item.showing))
        }
    }
    Dots {
        id: dots
        anchors.fill: parent
        // the cover watcher also runs for hearing, so pausing behind windows checks its own setting
        visible: !root.video
        running: root.awake && !root.video
        fps: Math.max(10, Math.min(60, root.cfg.Fps))
        speed: root.now.Speed / 100
        gain: 2.6 * root.now.Brightness / 100 * root.daylight * (root.pattern === "train" ? 0.85 : 1)      // the train's window is big and bright
        accent: root.dayAccent
        hotColor: root.dayHot
        background: root.mix("#090909", "#ededed", root.mode)
        lightness: root.mode
        pattern: root.video ? "blackhole" : root.pattern
        music: !!(musicWatch.item && musicWatch.item.playing)
        heard: !!(ears.item && ears.item.live)
        level: ears.item ? ears.item.level : 0
        bass: ears.item ? ears.item.bass : 0
        pointerPx: root.pointer
        day: root.outside ? day.item : null
        weather: sky.item && !scenery ? sky.item.kind : 0
        wet: sky.item ? sky.item.wet : 0
        storm: !!(sky.item && sky.item.storm) && !scenery
        season: { var i = ["spring", "summer", "autumn", "winter"].indexOf(root.cfg.SceneSeason); return i >= 0 ? i : day.item ? day.item.season : 0 }
        readonly property int picked: ["clear", "cloudy", "rain", "storm", "snow", "fog"].indexOf(root.cfg.SceneWeather)
        outdoors: picked >= 0 ? picked : sky.item ? sky.item.outdoors : 0
        falling: picked >= 0 || !sky.item ? 0.7 : sky.item.wet
        animals: root.cfg.SceneAnimals; cars: root.cfg.SceneCars
        paint: ({ soft: 0.5, full: 1 })[root.cfg.ScenePaint] || 0
        table: root.cfg.SceneTable
        over: root.over; cleared: !!(overs.item && overs.item.clears); hurry: !!(overs.item && overs.item.busy); rush: !!(overs.item && overs.item.rush)
        onTicked: dt => { if (overs.item) overs.item.step(dt) }
    }
    }
    // Only during a change of wallpaper
    Loader {
        id: turn
        anchors.fill: parent
        active: false; source: "Turn.qml"
        onLoaded: {
            item.of = stage
            item.duration = Math.min(900, 4 * Kirigami.Units.longDuration)
            item.kind = root.cfg.SmoothLook === "surprise" ? Shared.Screens.surprise() : Math.max(0, ["dots", "wipe", "spiral", "honeycomb"].indexOf(root.cfg.SmoothLook))
            item.ready = Qt.binding(() => root.arrived)
            item.took.connect(root.swap)
            item.done.connect(() => { var taken = turn.item.taken; turn.active = false; if (!taken) root.now = root.want })
        }
    }
    // Where the icon layer doesn't reach (strips beside panels that hide), the wallpaper does get the pointer. This takes it there, so
    // a web page doesn't hear it from the browser engine in those strips only.
    MouseArea { id: edge; anchors.fill: parent; enabled: root.web; hoverEnabled: true; acceptedButtons: Qt.NoButton }
    // In the middle there's room for the clock or the lyrics: while a song's words show, the clock makes way
    readonly property string clockPlace: root.cfg.DotClockPlace === "centre" && root.cfg.LyricsPlace === "middle" && words.item && words.item.showing ? (words.item.following ? "low" : "top") : root.cfg.DotClockPlace
    // The lyrics, drawn here so they take no room on the desktop
    Loader {
        id: words
        anchors.fill: parent
        active: root.cfg.Lyrics && root.fdLyricsBoards <= 0
        source: "WallLyrics.qml"
        onLoaded: {
            item.rest = Qt.binding(() => root.away || !root.visible || (root.cfg.PauseCovered && !!cover.item && cover.item.covered))
            item.place = Qt.binding(() => root.cfg.LyricsPlace)
            item.size = Qt.binding(() => root.cfg.LyricsSize)
            item.style = Qt.binding(() => root.cfg.LyricsStyle)
            item.backOpacity = Qt.binding(() => root.video && !root.dottedVideo && root.cfg.LyricsBack > 0 ? Math.max(88, root.cfg.LyricsBack) : root.cfg.LyricsBack)      // a plain video can be bright
            item.offset = Qt.binding(() => root.cfg.LyricsOffset)
            item.dark = Qt.binding(() => !root.light || (root.video && !root.dottedVideo))
            item.disc = Qt.binding(() => root.fdDisc)
            item.horizon = Qt.binding(() => root.fdHorizon)
        }
    }
}

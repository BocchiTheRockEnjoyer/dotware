import QtQuick

// The moving wallpaper (black hole, swirl, dunes, black hole → disc, jet, life, rain, starfield, ocean waves, houses, a riverwalk, the sea, a lake camp or a train window): a tiny picture with one pixel per dot (fed back into itself for the trails), then the dots drawn from it
Item {
    id: root
    property real fps: 20
    property bool running: true
    property real speed: 1
    property color accent: "#f3531a"
    property color hotColor: "#ff8f57"
    property color background: "#090909"
    property string pattern: "blackhole" // or "swirl", "dunes", "dive", "jet", "life", "rain", "stars", "waves", "houses", "riverwalk", "reef", "deepsea", "lake", "train"
    readonly property bool swirl: pattern === "swirl"
    readonly property bool dunes: pattern === "dunes"
    readonly property bool jet: pattern === "jet"       // for tall screens (jet.frag)
    readonly property bool rain: pattern === "rain"
    readonly property bool stars: pattern === "stars"
    readonly property bool waves: pattern === "waves"
    // Houses, the first of the scenes: a street that follows the day outside ("day", a Day.qml), or without one has a fine evening
    readonly property bool houses: pattern === "houses"
    readonly property bool river: pattern === "riverwalk"
    readonly property bool city: houses || river
    // The reef and the deep sea (sea.frag), with the fish where the clock says they are
    readonly property bool sea: pattern === "reef" || pattern === "deepsea"
    property var day: null
    // Scenes with seasons and weather (0 clear, 1 cloudy, 2 rain, 3 storm, 4 snow, 5 fog), which draw their own rain and snow
    readonly property bool scenery: ["lake", "train"].indexOf(pattern) >= 0
    property int season: 1               // 0 spring, 1 summer, 2 autumn, 3 winter
    property int outdoors: 0
    property real falling: 0.7           // how heavy that rain or snow is, 0..1
    property bool animals: true
    property bool cars: true             // the train window's roads, and who's on them
    property real paint: 0               // how much of a scene's own colours it shows in place of yours, 0..1 (the patterns that show a place have them)
    readonly property bool lake: pattern === "lake"
    Image { id: drawn; visible: false; source: root.lake ? "../shaders/lake.png" : "" }      // its people, animals and leafy tree
    // The train window: how far along its ride it is, in the far hills' own measure (train.frag), and what's on the table. It starts wherever
    // the clock says, so it isn't the same stretch every time you log in. Near things pass too quickly for ten frames a second.
    readonly property bool train: pattern === "train"
    readonly property real ride: 4800
    property real way: Date.now() / 1000 * 2.2 % ride
    property string table: "mug,books,plant,headphones,cat,lamp,scone"
    readonly property int things: ["mug", "teapot", "books", "laptop", "plant", "headphones", "cat", "lamp", "scone", "phone", "bottle"].reduce((n, k, i) => n + (table.split(",").indexOf(k) >= 0 ? 1 << i : 0), 0)
    // Scenes change little from frame to frame: ten a second look the same as more, unless rain or snow falls in front of them
    // (the reef's fish swim up to fifteen dots a second: at fifteen frames they never skip one, and an even four refreshes apart. No rain falls down there)
    readonly property real rate: rush ? Math.max(60, fps) : hurry ? fps : sea ? Math.min(pattern === "reef" ? 15 : 10, fps) : city && weather === 0 || scenery && !train && (outdoors < 2 || outdoors > 4) ? Math.min(10, fps) : fps
    property bool hurry: false           // something flies over them (Over.qml): their full rate until it has landed
    property bool rush: false            // and it's quick (Welcome back, Dot Search's ripple)
    property int tonight: 0
    readonly property bool tall: height > width * 1.05
    // Life: Conway's Game of Life (life.frag), a few generations a second. It starts over when its picture is new.
    readonly property bool life: pattern === "life"
    property bool turn: false            // this frame is a new generation
    property bool sow: true
    property vector4d patch: Qt.vector4d(0, 0, 0, 0)     // new dots landing this frame
    property real sinceTurn: 0
    property real sincePatch: 0
    property real landing: 0             // how hard the last hit was, until its dots have landed
    onLifeChanged: sow = true
    onGwChanged: sow = true
    onGhChanged: sow = true
    function live(dt) {
        sinceTurn += dt * speed * (1 + 0.6 * gale); sincePatch += dt * speed
        turn = sinceTurn >= 0.3; if (turn) sinceTurn = 0
        var few = sincePatch > 5
        patch = few || landing > 0 ? Qt.vector4d(Math.random() * gw, Math.random() * gh, few ? 4 : 2 + 4 * landing, Math.floor(Math.random() * 997)) : Qt.vector4d(0, 0, 0, 0)
        if (few) sincePatch = 0
        landing = 0
    }
    // Dive: the black hole, until music has played for a few seconds; then you dive into its ring and come out inside
    // the accretion disc (disc.frag). When the music has stopped for a while, you rise back out. "dive" goes 0 (black hole) to 1 (dunes) at a
    // steady pace and simply turns round if the music changes its mind halfway, so play/pause spam can't upset it.
    readonly property bool diving: pattern === "dive"
    readonly property real diveIn: 1.5       // seconds of music before diving in
    readonly property real diveOut: 4       // seconds of quiet before rising back out (gaps between songs don't count)
    readonly property real diveTime: 5      // seconds the whole move takes
    property real dive: 0
    property bool diveWant: false
    property double musicSince: Date.now()  // when the music last started or stopped
    onMusicChanged: musicSince = Date.now()
    // a moment after starting up (or when the pattern is picked), just show whichever fits, without the zoom
    property int settle: 2500
    Timer { interval: root.settle; running: root.diving; onTriggered: { root.diveWant = root.music; root.dive = root.music ? 1 : 0 } }
    // One camera move: the zoom keeps going all the way. It aims at the bottom of the ring, which flattens into a straight
    // line as you close in, and that line is where the disc's horizon sits, so you arrive level with it; halfway through
    // the disc starts showing, still coming towards you.
    readonly property real zoom: diving ? Math.pow(14, ease(dive)) : 1                // how far into the ring
    readonly property real sand: diving ? ease(Math.max(0, (dive - 0.4) / 0.6)) : 0   // how much of the disc shows
    function ease(t) { return t * t * (3 - 2 * t) }
    // The dive aims at the bottom of the bright ring; that point stays put on screen while everything grows around it,
    // so the hole slides up and away and the ring flattens into the horizon. (The ring is round, so its lowest point is
    // straight below the centre: focusR hole radii down.)
    property real focusR: 1.14         // the ring is drawn at 1.14 hole radii
    readonly property point aim: Qt.point(0.5 * gw, 0.52 * gh + focusR * 0.092 * gw)        // in dots
    readonly property point holeCentre: Qt.point((aim.x + (0.5 * gw - aim.x) * zoom) / gw, (aim.y + (0.52 * gh - aim.y) * zoom) / gh)
    property real density: swirl ? 180 : dunes || diving ? 280 : jet ? 140 : life ? 200 : (rain || stars || waves) && tall ? 140 : houses || sea ? (tall ? 135 : 200 * Math.max(1, width / Math.max(1, height) / 1.7)) : river ? (tall ? 190 : 288 * Math.max(1, width / Math.max(1, height) / 1.8)) : lake ? (tall ? 165 : 300 * Math.max(1, width / Math.max(1, height) / 2)) : train ? (tall ? 175 : 290 * Math.max(1, width / Math.max(1, height) / 2)) : 224   // dots across (the jet's screen is narrow)
    // Dunes: music and the pointer
    property bool music: false           // something is playing
    property real gale: 0                // follows music, over a few seconds
    property bool heard: false           // the music itself can be heard (see Audio.qml)
    property real level: 0               // its loudness and bass as heard, 0..1
    property real bass: 0
    property real ear: 0                 // eases in and out with "heard"
    property real lvl: 0                 // the heard numbers, smoothed per frame
    property real thump: 0
    property real kick: 0                // a flash on each hit, fading out
    // Each hit sends up a spray of sparks; the last four are followed, each with its age (seconds), seed and strength
    property vector4d sprayAge: Qt.vector4d(9, 9, 9, 9)
    property vector4d spraySeed: Qt.vector4d(0, 0, 0, 0)
    property vector4d sprayPow: Qt.vector4d(0, 0, 0, 0)
    property int spraySlot: 0
    function burst(strength) {
        if (life) landing = Math.max(landing, strength)
        if (!dunes && !diving && !jet) return
        kick = Math.max(kick, strength)
        var i = spraySlot = (spraySlot + 1) % 4, a = [sprayAge.x, sprayAge.y, sprayAge.z, sprayAge.w],
            s = [spraySeed.x, spraySeed.y, spraySeed.z, spraySeed.w], p = [sprayPow.x, sprayPow.y, sprayPow.z, sprayPow.w]
        a[i] = 0; s[i] = Math.floor(Math.random() * 997); p[i] = strength
        sprayAge = Qt.vector4d(a[0], a[1], a[2], a[3]); spraySeed = Qt.vector4d(s[0], s[1], s[2], s[3]); sprayPow = Qt.vector4d(p[0], p[1], p[2], p[3])
    }
    property point pointerPx: Qt.point(-1e5, -1e5)  // in item pixels
    property real stir: 0                // 1 when the pointer has just moved, fading out
    // Under the sea the fish come to see a pointer that moves, and lose interest when it has kept still for a while
    property vector4d lure: Qt.vector4d(0, 0, 0, -1)      // where they gather, how far they've come, and coming (1) or going (-1)
    property real drift: 0
    function follow(dt) {
        var there = pointerPx.x > -1e4, come = there && stir > 1e-4, l = lure
        if (!come && l.z <= 0) return
        var x = pointerPx.x * dpr / pitch, y = pointerPx.y * dpr / pitch, by = l.z > 0 ? Math.min(1, dt * 1.5) : 1, most = l.z > 0 ? 24 * dt : 1e5
        var dx = there ? Math.max(-most, Math.min(most, (x - l.x) * by)) : 0, dy = there ? Math.max(-most, Math.min(most, (y - l.y) * by)) : 0
        drift += ((l.z > 0 ? dx / dt : 0) - drift) * Math.min(1, dt * 2)
        lure = Qt.vector4d(l.x + dx, l.y + dy, Math.max(0, Math.min(1, l.z + (come ? dt : -dt) / 7)), l.w + ((come ? 1 : -1) - l.w) * Math.min(1, dt * 2))
    }
    property real near: 0                // 1 while the pointer is over the desktop, eased in and out
    onPointerPxChanged: stir = 1
    property real gain: 2.6
    property real trail: swirl ? 0.71 : dunes ? 0.5 : jet ? 0.55 : life ? 0.78 : rain ? 0.12 : city || lake ? 0.25 : sea ? 0.06 : train ? 0.05 : stars || waves ? 0.5 : 0.7
    property real lightness: 0           // 0 dark, 1 light
    readonly property real dpr: Screen.devicePixelRatio || 1
    readonly property real pitch: Math.max(3, Math.round(width * dpr / density))
    readonly property int gw: Math.ceil(width * dpr / pitch)
    readonly property int gh: Math.ceil(height * dpr / pitch)
    property real time: 3
    // the others jump to a new spot when their clock starts over, so it runs as long as the numbers stay exact (almost 2 hours)
    readonly property real lap: 6553.6
    // The weather where you are (from Dot Board Weather): 0 none, 1 rain, 2 snow; how heavy; storms flash now and then
    property int weather: 0
    property real wet: 0
    property real pour: 0                // real rain makes the rain pattern heavier (instead of drawing over it), eased in and out
    property bool storm: false
    property real flash: 0
    property real time2: 3               // the dunes' clock, while diving
    property real step: 1 / rate         // real seconds since the last frame
    property Item over: null             // what lies over the dots (Over.qml), or nothing
    property bool cleared: false         // and it has the screen to itself
    readonly property alias picture: feedback
    signal ticked(real dt)               // a frame, for what moves along with these

    Timer {
        interval: Math.round(1000 / root.rate); repeat: true; running: root.running && root.visible
        property double last: 0
        // after a pause (windows covered the desktop), skip the zoom nobody saw
        onRunningChanged: {
            last = 0
            if (running && root.diving) {
                var held = (Date.now() - root.musicSince) / 1000
                if (root.music && held >= root.diveIn) root.diveWant = true
                if (!root.music && held >= root.diveOut) root.diveWant = false
                root.dive = root.diveWant ? 1 : 0
            }
        }
        onTriggered: {
            var n = Date.now(), dt = last && n > last ? Math.min(0.1, (n - last) / 1000) : 1 / root.rate; last = n      // (the clock can be set back: a step below zero would black out the picture for good)
            root.gale += ((root.music ? 1 : 0) - root.gale) * Math.min(1, dt / 2.5)
            root.ear += ((root.heard ? 1 : 0) - root.ear) * Math.min(1, dt / 1.5)
            root.lvl += (root.level - root.lvl) * Math.min(1, dt * 6)
            root.thump += (root.bass - root.thump) * Math.min(1, dt * (root.bass > root.thump ? 25 : 8))
            root.kick *= Math.exp(-dt * 5)
            if (root.sprayAge.x < 9 || root.sprayAge.y < 9 || root.sprayAge.z < 9 || root.sprayAge.w < 9)
                root.sprayAge = Qt.vector4d(Math.min(9, root.sprayAge.x + dt), Math.min(9, root.sprayAge.y + dt), Math.min(9, root.sprayAge.z + dt), Math.min(9, root.sprayAge.w + dt))
            root.stir *= Math.exp(-dt * 1.2)
            root.near += ((root.pointerPx.x < -1e4 ? 0 : 1) - root.near) * Math.min(1, dt * 5)
            var hurry = 1 + 1.8 * root.gale + 1.6 * root.ear * root.lvl     // the dunes run faster with music
            if (root.storm && root.flash < 0.02 && Math.random() < dt / 9) root.flash = 1      // about every 9 s
            root.flash *= Math.exp(-dt * (root.flash > 0.6 ? 4 : 9))
            root.ticked(dt)
            root.step = dt; root.time = (root.time + dt * root.speed * (root.dunes || root.jet ? hurry : root.sea ? 1 + 0.3 * root.gale : 1)) % (root.dunes || root.jet ? root.lap : 655.36)     // the hole and the swirl repeat seamlessly there
            if (root.diving) {
                var held = (n - root.musicSince) / 1000
                if (root.music && held >= root.diveIn) root.diveWant = true
                if (!root.music && held >= root.diveOut) root.diveWant = false
                root.dive = Math.max(0, Math.min(1, root.dive + (root.diveWant ? dt : -dt) / root.diveTime))
                root.time2 = (root.time2 + dt * root.speed * hurry) % root.lap
            }
            if (root.train) root.way = (root.way + dt * root.speed * 2.2 * (1 + 0.9 * root.gale)) % root.ride
            if (root.rain) root.pour += ((root.weather === 1 ? root.wet : 0) - root.pour) * Math.min(1, dt / 4)
            if (root.life) root.live(dt)
            if (root.sea) root.follow(dt)
            if (root.city) root.tonight = Math.floor((n / 60000 - new Date(n).getTimezoneOffset() - 720) / 1440) % 1000      // from noon to noon
            // one new frame, only when the timer says so; while diving, only the pictures that can be seen
            if (!root.diving || root.sand < 1) feedback.scheduleUpdate()
            if (root.life && root.sow && !sown.running) sown.start()
            if (root.diving && root.sand > 0) feedback2.scheduleUpdate()
        }
    }
    Timer { id: sown; interval: 60; onTriggered: root.sow = false }      // once that frame has been drawn
    ShaderEffect {
        id: field
        width: root.gw; height: root.gh
        property var prev: feedback
        property size grid: Qt.size(root.gw, root.gh)
        property real time: root.time
        property real keep: Math.pow(root.trail, root.step * 9)
        property real inject: Math.max(0.08, 1 - keep) * (root.swirl ? 1.15 : 0.95)
        property real holeSize: root.swirl ? 0.35 : 0.092 * root.zoom
        property real grow: Math.sqrt(root.zoom)      // up close, the orbiting dots smear into streaks
        property real bend: 1
        property real ring: 1
        property real stars: 0.5
        property real spread: root.swirl ? 1.3 : 1
        property real flat_: root.swirl ? 0.38 : 0.65
        property real tilt: (root.swirl ? -18 : 12) * Math.PI / 180
        property point centre: root.swirl ? Qt.point(0.27, 0.5) : root.diving ? root.holeCentre : Qt.point(0.5, 0.52)
        property real gale: root.gale
        property real thump: root.ear * root.thump
        property real kick: root.ear * root.kick
        property vector4d sprayAge: root.sprayAge
        property vector4d spraySeed: root.spraySeed
        property vector4d sprayPow: root.sprayPow
        property point pointer: root.sea ? Qt.point(-1e5, -1e5) : Qt.point(root.pointerPx.x * root.dpr / root.pitch, root.pointerPx.y * root.dpr / root.pitch)
        property real stir: root.stir
        property real turn: root.turn ? 1 : 0
        property real sow: root.sow ? 1 : 0
        property vector4d patch_: root.patch
        property real wet: root.pour
        property real stride: root.step * root.speed
        property real sunUp: root.day ? root.day.up : -30
        property real sunTurn: root.day ? root.day.turn : root.lake ? -0.857 : 0.83
        property real homes: root.day ? root.day.homes : 0.85
        property real tonight: (root.tonight + Math.abs(Screen.virtualX * 7 + Screen.virtualY * 13) % 997) % 1000     // every screen has its own neighbours
        property vector4d lure: root.lure
        property real drift: root.drift
        property real pale: root.lightness
        property var figures: drawn
        property real season: root.season
        property real outdoors: root.outdoors
        property real falling: root.falling
        property real animals: root.animals ? 1 : 0
        property real cars: root.cars ? 1 : 0
        property real way: root.way
        property real things: root.things
        property real light: root.lightness
        fragmentShader: Qt.resolvedUrl("../shaders/" + (root.swirl ? "swirl" : root.dunes ? "dunes" : root.jet ? "jet" : root.life ? "life" : root.rain ? "rain" : root.stars ? "stars" : root.waves ? "waves" : root.houses ? "houses" : root.river ? "riverwalk" : root.sea ? root.pattern : root.lake ? "lake" : root.train ? "train" : "field") + ".frag.qsb")
    }
    ShaderEffectSource {
        id: feedback
        sourceItem: field
        hideSource: true
        recursive: true
        live: false
        smooth: false
        format: ShaderEffectSource.RGBA16F
        textureSize: Qt.size(root.gw, root.gh)
        width: 1; height: 1; opacity: 0
    }
    // the accretion disc, while diving (otherwise a single unused dot)
    ShaderEffect {
        id: field2
        width: root.diving ? root.gw : 1; height: root.diving ? root.gh : 1
        property var prev: feedback2
        property size grid: Qt.size(width, height)
        property real time: root.time2
        property real keep: Math.pow(0.5, root.step * 9)
        property real gale: root.gale
        property real thump: root.ear * root.thump
        property real kick: root.ear * root.kick
        property vector4d sprayAge: root.sprayAge
        property vector4d spraySeed: root.spraySeed
        property vector4d sprayPow: root.sprayPow
        property real horizon: root.aim.y / root.gh
        fragmentShader: Qt.resolvedUrl("../shaders/disc.frag.qsb")
    }
    ShaderEffectSource {
        id: feedback2
        sourceItem: field2
        hideSource: true
        recursive: true
        live: false
        smooth: false
        format: ShaderEffectSource.RGBA16F
        textureSize: Qt.size(field2.width, field2.height)
        width: 1; height: 1; opacity: 0
    }
    ShaderEffect {
        anchors.fill: parent
        property var field: feedback
        property var field2: root.diving ? feedback2 : feedback
        property real sand: root.diving ? root.sand : 0
        property point sandFocus: root.aim
        property real sandScale: 1 + 2.5 * (1 - sand)
        property real sandDrop: 0
        property size grid: Qt.size(root.gw, root.gh)
        property size res: Qt.size(width * root.dpr, height * root.dpr)
        property real pitch: root.pitch
        property real size: Math.min(1, (root.swirl ? 0.9 : root.dunes ? 0.82 : root.jet ? 0.8 : root.life ? 0.78 : root.rain || root.stars || root.waves || root.city || root.sea || root.lake || root.train ? 0.82 : 0.5 + 0.32 * sand) * (1 + 0.24 * root.lightness))
        property real unlit: Math.min(1, 0.35 + 0.1 * root.lightness)
        property real square: 0
        property real gain: root.gain * (root.swirl ? 1.8 : 1) * (1 + 0.55 * root.lightness)    // stronger in light mode, where pale dots vanish
        property color ink: "#1e1e1e"
        property real fade: root.swirl ? 60 : 1
        property color col: root.accent
        property color hot: root.city || root.sea || root.lake || root.train ? Qt.tint(root.hotColor, Qt.rgba(1, 1, 1, 0.5 * (1 - root.lightness))) : root.hotColor      // lamps are nearly white
        property color bg: root.background
        property point lastPtr: Qt.point(-1e5, -1e5)     // stays put while the effect eases out
        property point ptr: root.sea || root.pointerPx.x < -1e4 ? lastPtr : Qt.point(root.pointerPx.x * root.dpr, root.pointerPx.y * root.dpr)
        onPtrChanged: if (!root.sea && root.pointerPx.x > -1e4) lastPtr = ptr
        // black hole, swirl and starfield part around the pointer here; dunes, rain, waves and the scenes do it in their own picture
        property real pull: root.dunes || root.jet || root.life || root.rain || root.waves || root.city || root.sea || root.scenery ? 0 : root.near
        property real time: root.time
        property real weather: root.rain || root.sea || root.scenery ? 0 : root.weather      // these have their own
        property real wet: root.wet
        property real flash: root.sea ? 0 : root.flash
        property real paint: root.scenery || root.city || root.sea ? root.paint : 0
        property var over: root.over || feedback
        property size overGrid: grid
        property real cleared: root.cleared ? 1 : 0
        fragmentShader: Qt.resolvedUrl(root.over ? "../shaders/dots-over.frag.qsb" : "../shaders/dots.frag.qsb")
    }
}

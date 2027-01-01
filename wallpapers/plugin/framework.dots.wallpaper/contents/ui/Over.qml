import QtQuick

// What lies over the wallpaper's dots, for the patterns (Dots.qml) and whatever is drawn in dots (Video.qml) alike: the clock, the
// dots flying in after unlocking, and the ripple when Dot Search opens. While there's nothing, the dots are drawn by shaders that know nothing of it. "map" is a picture with one pixel per dot that their shaders look up (over.frag says what's in it).
// It's only drawn again when something in it changes. Another effect that bends or lights the dots is one more item in the sheet.
Item {
    id: over
    property int gw: 224                 // the wallpaper's dots, across and down
    property int gh: 140
    property bool shown: false           // the desktop can be seen
    property bool moves: false           // and things may move
    property int fps: 20
    property bool driven: false          // the pattern's own frames call step(): then there are none of our own
    property Item picture: null          // what the dots are drawn from: a pixel per dot, or (filmic) a picture
    property bool filmic: false
    property real lightness: 0
    readonly property alias map: held
    readonly property bool active: clock || come < 1 || rung || partying || charging
    readonly property bool busy: since >= 0 || come < 1 && !waiting || wave >= 0 || halo !== haloTo || partying || charging
    readonly property bool rush: come < 1 && !waiting || wave >= 0 || partying || charging      // moves fast, and not for long: at least 60 frames a second, whatever the wallpaper's own are
    onMovesChanged: if (!moves) rest()
    onShownChanged: { rest(); look(true) }
    function rest() { come = waiting ? aloft : 1; since = -1; loose = 0; wave = -1; haloTo = 0; halo = 0; bang = -1; plug = -1 }      // everything in its place
    Timer {
        interval: Math.round(1000 / (over.rush ? Math.max(60, over.fps) : over.fps)); repeat: true; running: over.busy && over.shown && over.moves && !over.driven
        property double last: 0
        onRunningChanged: last = 0
        onTriggered: { var n = Date.now(); over.step(last && n > last ? Math.min(0.1, (n - last) / 1000) : 1 / over.fps); last = n }
    }
    function step(dt) {
        if (come < 1 && !waiting) come = Math.min(1, come + dt / 2.5)
        if (wave >= 0) { wave += dt; if (wave > 2.6) wave = -1 }
        if (halo !== haloTo) halo = haloTo ? Math.min(1, halo + dt * 3) : Math.max(0, halo - dt * 4)
        if (bang >= 0) { bang += dt; if (bang > partyLength + 4) bang = -1 }
        if (plug >= 0) { plug += dt; if (plug > chargeLength) plug = -1 }
        if (since < 0) return
        var was = since; since += dt; clockwork = (clockwork + dt) % 6283
        if (since < scatter) loose = since / scatter
        else if (since < scatter + roam) loose = 1
        else if (since < scatter + roam + gather) { if (was < scatter + roam) put(read()); loose = 1 - ease((since - scatter - roam) / gather) }
        else { since = -1; loose = 0; look(true) }      // (only the clock: fireworks or another animation may be going on)
    }
    function ease(t) { return t * t * (3 - 2 * t) }

    // Welcome back: the dots fly in from everywhere and form the picture. They get ready behind the lock screen (wait), so that nothing has to
    // be loaded, and the whole picture isn't seen, as it goes
    property real come: 1
    property bool waiting: false
    property bool hidden: false          // they waited, so the picture needn't fade first
    onComeChanged: if (come >= 1) hidden = false
    readonly property real aloft: 0.24   // where they wait: already in the air. From 0 the screen would stay black for half a second after unlocking
    function wait() { waiting = hidden = true; come = aloft }
    function welcome() { var was = waiting; waiting = false; if (shown && moves) come = was ? aloft : 0; else if (was) come = 1 }
    function skip() { if (waiting) { waiting = false; come = 1 } }
    Timer { interval: 5000; running: over.come < 1 && !over.waiting; onTriggered: over.come = 1 }      // whatever happens, the wallpaper is back by then

    // Dot Search: one soft ripple runs out from its box, and a little light stays round it until it closes
    property rect box: Qt.rect(0, 0, 0, 0)       // in parts of the screen
    property real wave: -1               // seconds since the ripple set off, or -1
    property real halo: 0
    property real haloTo: 0
    readonly property bool rung: wave >= 0 || halo > 0 || haloTo > 0
    function ring(at) { if (shown && moves) { box = at; wave = 0; haloTo = 1 } }
    function unring() { haloTo = 0 }

    // Fireworks (party.frag), for so many seconds, with a year written under them or 0
    property real bang: -1               // seconds since the first rocket, or -1
    property real partyLength: 14
    property real partySeed: 0
    property vector4d year: none
    readonly property vector4d none: Qt.vector4d(10, 10, 10, 10)
    readonly property bool partying: bang >= 0
    function party(y, length) {
        if (!shown || !moves) return false
        if (partying && !y && year.x < 10) return true       // a countdown to New Year ends at the same moment: the long ones with the year go on
        year = y ? Qt.vector4d(Math.floor(y / 1000) % 10, Math.floor(y / 100) % 10, Math.floor(y / 10) % 10, y % 10) : none
        partySeed = Math.random(); partyLength = length; bang = 0
        return true
    }
    // The charger has been plugged in: a number, a ripple, a counter or a plant (charge.frag), or the little guy (guy.frag)
    property real plug: -1               // seconds since, or -1
    readonly property var chargeLooks: ({ number: [0, 4.6], quiet: [1, 4.6], counter: [2, 4.6], plant: [3, 4.6], chest: [4, 4.5], pump: [5, 4.75] })
    property int chargeKind: 0
    property real chargeLength: 4.6
    property int percent: 0
    readonly property bool charging: plug >= 0
    readonly property bool clears: charging && chargeKind !== 1       // only the quiet one leaves the picture as it is
    function charge(p, look) {
        if (!shown || !moves) return false
        var l = chargeLooks[look] || chargeLooks.number
        chargeKind = l[0]; chargeLength = l[1]; percent = Math.max(0, Math.min(100, p)); plug = 0
        return true
    }

    // The clock. It's drawn once a minute; in between, the wallpaper's own frames carry it along
    property bool clock: false
    property string style: "woven"       // or "starlings", "fireflies": these scatter when the minute changes, fly and come together again
    property string hours: "auto"        // or "12", "24"
    property string place: "centre"      // or "top", "low"
    property string size: "medium"       // or "small", "large"
    readonly property bool woven: style !== "starlings" && style !== "fireflies"
    readonly property bool twelve: hours === "12" || hours !== "24" && /a/i.test(Qt.locale().timeFormat(Locale.ShortFormat))
    readonly property real scatter: 1.8  // seconds
    readonly property real roam: 3.5
    readonly property real gather: 2.2
    property real since: -1              // seconds since they took off, or -1
    property real loose: 0               // 0: they're the time, 1: they all fly
    property real clockwork: 0
    property vector4d digits: Qt.vector4d(10, 10, 10, 10)      // 10: none
    function read() {
        var d = new Date(), h = twelve ? (d.getHours() + 11) % 12 + 1 : d.getHours(), m = d.getMinutes()
        return Qt.vector4d(twelve && h < 10 ? 10 : Math.floor(h / 10), h % 10, Math.floor(m / 10), m % 10)
    }
    function put(d) { digits = d }
    function look(now) {
        if (!clock || !shown) return
        var d = read()
        if (now || woven || !moves) { if (since < 0 || now) put(d) } else if (since < 0 && (d.x !== digits.x || d.y !== digits.y || d.z !== digits.z || d.w !== digits.w)) take(0)
    }
    function take(from) { clockwork = Math.random() * 1000; since = from; loose = from > 0 ? 1 : 0 }
    onTwelveChanged: look(true)
    onClockChanged: begin()
    onStyleChanged: begin()
    // just chosen: they come together from the air
    function begin() { since = -1; loose = 0; look(true); if (clock && !woven && shown && moves) take(scatter + roam - 1) }
    // (never more than ten seconds away: a timer stands still while the computer sleeps)
    Timer {
        repeat: true; running: over.clock && over.shown
        function next() { interval = Math.min(10000, 60000 - Date.now() % 60000 + 20) }
        onRunningChanged: if (running) next()
        onTriggered: { over.look(false); next() }
    }
    readonly property bool tall: gh > gw * 1.05
    readonly property int cell: Math.max(2, Math.round(gw * (tall ? { small: 0.5, large: 0.86 }[size] || 0.68 : { small: 0.3, large: 0.7 }[size] || 0.46) / 25))
    readonly property real middle: ({ top: 0.21, low: 0.74 })[place] || 0.5
    readonly property point at: Qt.point(Math.floor((gw - (digits.x > 9 ? 31 : 25) * cell) / 2), Math.floor(gh * middle - 3.5 * cell))

    Item {
        id: sheet
        width: over.gw; height: over.gh
        ShaderEffect {
            anchors.fill: parent; blending: false
            property size grid: Qt.size(over.gw, over.gh)
            property vector4d digits: over.digits
            property point at: over.at
            property real cell: over.cell
            property real solid: flock.visible ? 0 : 1
            property real woven: over.woven ? 1 : 0
            property real quiet: over.clock ? (over.woven ? 0.55 : 0.75) * (1 - over.loose) : 0
            property real dim: over.clock ? 0.5 * over.loose : 0
            property real come: over.come
            property real filmic: over.filmic ? 1 : 0
            property real lightness: over.lightness
            property real hidden: over.hidden ? 1 : 0
            property var pic: over.come < 1 ? over.picture : nothing    // (only then, or every new frame of it would draw this again)
            fragmentShader: Qt.resolvedUrl("../shaders/over.frag.qsb")
        }
        ShaderEffect {
            id: flock
            anchors.fill: parent
            visible: over.clock && !over.woven && over.since >= 0
            property size grid: Qt.size(over.gw, over.gh)
            property vector4d digits: over.digits
            property point at: over.at
            property real cell: over.cell
            property real columns: flock.mesh.resolution.width
            property real loose: over.loose
            property real kind: over.style === "fireflies" ? 1 : 0
            property real t: over.clockwork
            // 19 cells of 6 x 6 squares for each of the four digits and two for the colon, four columns for each square
            mesh: GridMesh { resolution: Qt.size((4 * 19 + 2) * 36 * 4 - 1, 1) }
            vertexShader: Qt.resolvedUrl("../shaders/flock.vert.qsb")
            fragmentShader: Qt.resolvedUrl("../shaders/flock.frag.qsb")
        }
        ShaderEffect {
            anchors.fill: parent
            visible: over.rung
            property size grid: Qt.size(over.gw, over.gh)
            property vector4d box: Qt.vector4d(over.box.x * over.gw, over.box.y * over.gh, over.box.width * over.gw, over.box.height * over.gh)
            property real since: over.wave
            property real halo: over.ease(over.halo)
            property real fade: over.haloTo > 0 ? 1 : over.ease(over.halo)
            fragmentShader: Qt.resolvedUrl("../shaders/ring.frag.qsb")
        }
        ShaderEffect {
            anchors.fill: parent
            visible: over.partying
            property size grid: Qt.size(over.gw, over.gh)
            property vector4d digits: over.year
            property real t: over.bang
            property real len: over.partyLength
            property real every: 0.6
            property real seed: over.partySeed
            fragmentShader: Qt.resolvedUrl("../shaders/party.frag.qsb")
        }
        ShaderEffect {
            anchors.fill: parent
            visible: over.charging && over.chargeKind < 4
            property size grid: Qt.size(over.gw, over.gh)
            property real kind: over.chargeKind
            property real percent: over.percent
            property real t: over.plug
            property real len: over.chargeLength
            property real lightness: over.lightness
            fragmentShader: Qt.resolvedUrl("../shaders/charge.frag.qsb")
        }
        Loader {
            anchors.fill: parent
            active: over.charging && over.chargeKind > 3
            sourceComponent: ShaderEffect {
                property size grid: Qt.size(over.gw, over.gh)
                property real kind: over.chargeKind - 4
                property real percent: over.percent
                property real t: over.plug
                property real lightness: over.lightness
                property var sheet: Image { visible: false; smooth: false; source: Qt.resolvedUrl("../shaders/guy.png") }
                fragmentShader: Qt.resolvedUrl("../shaders/guy.frag.qsb")
            }
        }
    }
    ShaderEffectSource { id: nothing; visible: false; sourceItem: Item { width: 1; height: 1 } }
    ShaderEffectSource {
        id: held
        sourceItem: sheet; hideSource: true; visible: false; live: true; smooth: false
        format: ShaderEffectSource.RGBA16F
        textureSize: Qt.size(over.gw, over.gh)
    }
}

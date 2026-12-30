import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import "DotFont.js" as DotFont
import "Layouts.js" as Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    readonly property color accent: Kirigami.Theme.highlightColor     // follows the colour scheme, no restart needed
    id: root

    BoardLook { id: look }      // the scheme-following board colours (BoardLook.qml)

    readonly property bool dark: look.dark      // kept here for the onDarkChanged handlers
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    // "Dense dots" doubles the dots each way: the same pictures and digits in finer dots, and 5x7 letters
    readonly property bool dense: Plasmoid.configuration.dense || layout !== "classic"
    // "classic", or one of Layouts.js', always in fine dots; a round board has its own
    readonly property string layout: ["hours", "strip", "range", "scene", "week", "words", "tiles"].indexOf(Plasmoid.configuration.layout) >= 0 && !look.round ? Plasmoid.configuration.layout : "classic"
    onLayoutChanged: Qt.callLater(draw)
    readonly property int cols: round ? 62 : dense ? 128 : 64
    readonly property int rows: round || dense ? 62 : 31
    readonly property bool round: look.round      // a circle: the picture and the temperature, the ring from the day's low to its high
    onRoundChanged: Qt.callLater(draw)
    onDenseChanged: Qt.callLater(draw)       // once the board has both its new width and height
    readonly property string city: Plasmoid.configuration.city.trim()
    readonly property bool f: Plasmoid.configuration.fahrenheit
    // With both units the board takes turns, a letter under the degree mark saying which
    readonly property bool both: Plasmoid.configuration.bothUnits
    property bool swapped: false
    onBothChanged: { swapped = false; draw() }
    onSwappedChanged: draw()
    Timer { interval: 6000; repeat: true; running: root.both && !!root.cur; onTriggered: root.swapped = !root.swapped }
    function temp(v) { return Math.round(!swapped ? v : f ? (v - 32) * 5 / 9 : v * 9 / 5 + 32) }
    readonly property bool animate: Plasmoid.configuration.animate

    // ---- data ----
    property var cur: null
    property var days: []
    property var hours: []      // this hour and the next twelve: { t, c, h (0-23, there), day }
    property string place: ""
    property string err: ""
    property int req: 0
    property int tries: 0
    property double last: 0
    // Fetched with curl: Qt's own requests can hang on HTTPS (Qt 6.12 with OpenSSL 4 and HTTP/2)
    property int calls: 0
    function get(url, cb) {
        var n = ++calls, id = req
        fetcher.wanted[n] = function (code, out) {
            if (id !== root.req) return
            if (code !== 0) return root.failed("NO SIGNAL")
            try { cb(JSON.parse(out)) } catch (e) { root.failed("NO SIGNAL") }
        }
        fetcher.connectSource("curl -sf --max-time 15 '" + url.replace(/'/g, "%27") + "' # " + n)
    }
    P5Support.DataSource {
        id: fetcher
        engine: "executable"
        property var wanted: ({})
        onNewData: function (cmd, data) {
            disconnectSource(cmd)
            var n = Number(cmd.split("# ").pop()), f = wanted[n]; delete wanted[n]
            if (f) f(data["exit code"], data["stdout"] || "")
        }
    }
    // Keeps showing the last weather when there's a hiccup, and tries again soon
    function failed(why) { err = why; tries++; last = Date.now() - 1800000 + Math.min(600000, 30000 * tries); draw() }
    function refresh() {
        req++; err = ""; last = Date.now()
        if (!city) { cur = null; days = []; hours = []; draw(); fetcher.connectSource("rm -f \"$HOME/.cache/framework-dots/weather\""); return }
        get("https://geocoding-api.open-meteo.com/v1/search?count=1&name=" + encodeURIComponent(city), g => {
            if (!g.results || !g.results.length) { root.cur = null; root.err = "CITY NOT FOUND"; root.draw(); return }
            var p = g.results[0]
            get("https://api.open-meteo.com/v1/forecast?latitude=" + p.latitude + "&longitude=" + p.longitude + "&current=temperature_2m,weather_code,is_day&hourly=temperature_2m,weather_code,is_day&forecast_hours=13&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max&forecast_days=5&timezone=auto&temperature_unit=" + (root.f ? "fahrenheit" : "celsius"), w => {
                root.place = p.name; root.tries = 0
                root.cur = { t: w.current.temperature_2m, c: w.current.weather_code, d: w.current.is_day }
                root.days = w.daily.time.map((t, i) => ({ d: t, c: w.daily.weather_code[i], hi: w.daily.temperature_2m_max[i], lo: w.daily.temperature_2m_min[i], p: w.daily.precipitation_probability_max[i] || 0 }))
                var hr = w.hourly
                root.hours = hr && hr.time ? hr.time.map((t, i) => ({ t: hr.temperature_2m[i], c: hr.weather_code[i], h: Number(t.slice(11, 13)), day: hr.is_day[i] })).filter(x => x.t !== null && x.c !== null) : []
                root.draw()
                // for the wallpaper's rain and snow: the weather code, day or night, and when; for its day and night, roughly where
                fetcher.connectSource("mkdir -p \"$HOME/.cache/framework-dots\" && printf '%s %s %s %s %s\\n' " + (Number(root.cur.c) || 0) + " " + (Number(root.cur.d) || 0) + " " + Math.floor(Date.now() / 1000) + " " + Number(p.latitude).toFixed(1) + " " + Number(p.longitude).toFixed(1) + " > \"$HOME/.cache/framework-dots/weather\"")
            })
        })
    }
    function newPlace() { cur = null; days = []; hours = []; tries = 0; refresh() }
    onCityChanged: newPlace()
    onFChanged: newPlace()
    Component.onCompleted: refresh()
    // Checks the clock rather than counting, so it catches up after sleep
    Timer { interval: 15000; repeat: true; running: root.city !== ""; onTriggered: if (Date.now() - root.last >= 1800000 || Date.now() < root.last) root.refresh() }

    // ---- drawing ----
    property bool week: false
    property int frame: 0
    property var target: []     // 0 off, 1 ink, 2 accent, 3 dim, 5 faint, 6 quiet, 7 soft
    property var changed: []
    signal repaint(bool all)

    // 11x11. A letter is a part that moves: o accent, a b c rain or snow dots by turn, x flash
    readonly property var pics: ({
        sun: [".....o.....", ".o.......o.", "...........", "....ooo....", "...ooooo...", "o..ooooo..o", "...ooooo...", "....ooo....", "...........", ".o.......o.", ".....o....."],
        moon: ["....###....", "..##.......", ".##........", ".##........", "##.........", "##.........", "##........#", ".##......#.", ".###...##..", "..#######..", "....###...."],
        partly: ["......o....", "...o.....o.", ".....ooo...", "....ooooo..", "..###oooo.o", ".#...#ooo..", "#.....##...", "#.......#..", ".#######...", "...........", "..........."],
        cloud: ["...........", "...........", "....###....", "..##...#...", ".#......##.", "#.........#", "#.........#", ".#########.", "...........", "...........", "..........."],
        rain: ["....###....", "..##...#...", ".#......##.", "#.........#", "#.........#", ".#########.", "...........", "..a..b..c..", "..b..c..a..", "..c..a..b..", "..a..b..c.."],
        snow: ["....###....", "..##...#...", ".#......##.", "#.........#", "#.........#", ".#########.", "...........", ".a..b..c..a", "...c..a..b.", ".b..c..a..b", "...a..b..c."],
        fog: ["...........", ".#########.", "...........", "#######....", "...........", "..#########", "...........", "########...", "...........", "...#######.", "..........."],
        storm: ["....###....", "..##...#...", ".#......##.", "#.........#", "#.........#", ".#########.", ".....xx....", "....xx.....", "...xxxxx...", ".....xx....", "....xx....."] })
    function kind(c, day) { return c <= 1 ? (day === 0 ? "moon" : "sun") : c === 2 ? (day === 0 ? "cloud" : "partly") : c === 3 ? "cloud" : c <= 48 ? "fog" : c >= 95 ? "storm" : (c >= 71 && c <= 77) || c === 85 || c === 86 ? "snow" : "rain" }
    function words(c) { return c === 0 ? "CLEAR" : c === 1 ? "FAIR" : c === 2 ? "CLOUDY" : c === 3 ? "OVERCAST" : c <= 48 ? "FOG" : c <= 57 ? "DRIZZLE" : c <= 67 ? "RAIN" : c <= 77 ? "SNOW" : c <= 82 ? "SHOWERS" : c <= 86 ? "SNOW" : "STORM" }
    readonly property bool twelve: ({ "12": true, "24": false })[Plasmoid.configuration.hours] ?? /a/i.test(Qt.locale().timeFormat(Locale.ShortFormat))      // 12 or 24 hours (Dot Settings), or as KDE has it
    function stamp(h) { return twelve ? (h % 12 || 12) + (h < 12 ? "AM" : "PM") : h + ":00" }
    // the dot letters have no accents, and some letters aren't an accent on another one
    readonly property var alike: ({ "\u0142": "l", "\u0141": "L", "\u00f8": "o", "\u00d8": "O", "\u0111": "d", "\u0110": "D", "\u00f0": "d", "\u00d0": "D", "\u0131": "i", "\u00e6": "ae", "\u00c6": "AE", "\u0153": "oe", "\u0152": "OE", "\u00fe": "th", "\u00de": "Th", "\u2018": "'", "\u2019": "'", "\u02bb": "'", "\u02bc": "'" })
    function plain(s) { return String(s).normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/[^\x00-\x7f]/g, c => alike[c] || c).toUpperCase() }

    // moved: only the picture moved, so just the dots that changed are drawn again. That leaves a trace of their soft edges,
    // so anything new, and every tenth second or so of moving, is drawn from scratch.
    function draw(moved) {
        // u: grid dots per dot of the normal board's layout (2 when dense)
        var t = new Array(cols * rows).fill(0), fr = frame, move = animate, u = dense ? 2 : 1
        function put(x, y, s) { if (x >= 0 && y >= 0 && x < cols && y < rows) t[y * cols + x] = s }
        function word(str, x, y, s) { if (dense) DotFont.write(put, DotFont.fine, str, x, y + 1, s); else DotFont.write(put, DotFont.small, str, x, y, s) }
        function wide(str) { return DotFont.width(dense ? DotFont.fine : DotFont.small, str) }
        function pic(name, x, y, z, quiet) {
            var g = pics[name], turn = move && !quiet ? fr % 3 : 0
            for (var r = 0; r < 11; r++) for (var c = 0; c < 11; c++) {
                var v = g[r][c], s = 0
                if (v === "#") s = 1
                else if (v === "o") { s = 2; if (name !== "partly" && move && !quiet && (r === 0 || r === 10 || c === 0 || c === 10 || ((r === 1 || r === 9) && (c === 1 || c === 9)))) s = (fr >> 2) % 2 === ((r + c) % 10 === 5 ? 0 : 1) ? 2 : 3 }
                else if (v === "x") s = move && !quiet ? (fr % 14 === 0 || fr % 14 === 2 ? 1 : 2) : 2
                else if (v === "a" || v === "b" || v === "c") s = "abc".indexOf(v) === (name === "snow" ? (fr >> 1) % 3 : turn) && move && !quiet ? 2 : 3
                if (v === "a" || v === "b" || v === "c") {         // drops: rain falls in streaks, snow in flakes
                    var dw = Math.max(1, z >> 1), dh = name === "rain" && z > 1 ? z : dw
                    for (var q1 = 0; q1 < dw * dh; q1++) put(x + c * z + q1 % dw, y + r * z + Math.floor(q1 / dw), s)
                    continue
                }
                if (s) for (var q = 0; q < z * z; q++) put(x + c * z + q % z, y + r * z + Math.floor(q / z), s)
            }
        }
        function centre(str, y, s) { word(str, Math.round((cols - wide(str)) / 2), y, s) }
        if (round) {
            var small = DotFont.fine, mid = function (str, y, s) { DotFont.middle(put, small, str, y, s) }, day = days[0]
            if (!cur) { pic(!city ? "partly" : err ? "cloud" : "sun", 20, 10, 2); mid(!city ? "SET CITY" : err ? "NO DATA" : "LOADING", 36, !city || !err ? 1 : 2) }
            else if (week && day) { mid(plain(place), 12, 1); mid("H " + temp(day.hi) + "°", 23, 1); mid("L " + temp(day.lo) + "°", 33, 3); mid(Math.round(day.p) + "%", 44, day.p >= 50 ? 2 : 3) }
            else { pic(kind(cur.c, cur.d), 20, 8, 2); DotFont.number(put, temp(cur.t) + "°", 34, 1, 2); if (both) mid(f !== swapped ? "F" : "C", 50, 2) }
            DotFont.fill(put, cur && day && day.hi > day.lo ? Math.max(0.02, Math.min(1, (cur.t - day.lo) / (day.hi - day.lo))) : 0, 1)
        } else if (!cur) {
            if (!city) { pic("partly", 26 * u, 4 * u, u); centre("SET YOUR CITY", 19 * u, 1); centre("RIGHT-CLICK", 25 * u, 3) }
            else { pic(err ? "cloud" : "sun", 26 * u, 5 * u, u); centre(err || "LOADING", 21 * u, err ? 2 : 3) }
        } else if (week && days.length) {
            for (var i = 0; i < Math.min(5, days.length); i++) {
                var d = days[i], x = u * (2 + Math.round(i * 12.25)), nm = new Date(d.d + "T12:00:00").toLocaleDateString(Qt.locale("en_US"), "ddd").slice(0, 2).toUpperCase()
                word(nm, x + Math.round((11 * u - wide(nm)) / 2), 2 * u, i === 0 ? 2 : 1)
                pic(kind(d.c, 1), x, 8 * u, u, true)
                var hi = String(temp(d.hi)); word(hi, x + Math.max(0, Math.round((11 * u - wide(hi)) / 2)), 21 * u, 1)
                for (var b = 0; b < 11 * u; b++) for (var bb = 0; bb < u; bb++) put(x + b, 28 * u + bb, b < Math.round(d.p / 100 * 11 * u) ? 2 : 3)
            }
        } else if (layout !== "classic" && days.length) {
            var dayOf = q => ({ hi: temp(q.hi), lo: temp(q.lo), p: Math.round(q.p), c: q.c, name: new Date(q.d + "T12:00:00").toLocaleDateString(Qt.locale("en_US"), "ddd").slice(0, 2).toUpperCase() })
            Layouts.draw(layout, put, pic, { name: plain(place), words: words(cur.c), kind: kind(cur.c, cur.d), t: temp(cur.t), unit: both ? (f !== swapped ? "F" : "C") : "",
                day: dayOf(days[0]), days: days.slice(1).map(dayOf), hours: hours.map(q => ({ t: temp(q.t), c: q.c, h: q.h, day: q.day })),
                kindOf: kind, wet: c => c > 48, stamp: stamp, frame: move ? fr : 0 })
            if (err) for (var e2 = 0; e2 < 4; e2++) put(cols - 6 + e2 % 2, rows - 6 + (e2 >> 1), 2)      // last update failed
        } else {
            // A long name takes the whole line; the picture already says what the weather is
            var nm2 = plain(place).slice(0, dense ? 20 : 15).trim(), cond = words(cur.c)
            word(nm2, 3 * u, 2 * u, 1)
            if (wide(nm2) + wide(cond) + 9 * u <= cols) word(cond, cols - 3 * u - wide(cond), 2 * u, 2)
            pic(kind(cur.c, cur.d), 2 * u, 8 * u, 2 * u)
            var s = String(Math.abs(temp(cur.t))), neg = temp(cur.t) < 0, step = (s.length > 2 ? 11 : 12) * u, z2 = 2 * u
            var tw = s.length * step - 2 * u + 4 * u + (neg ? 6 * u : 0), tx = 27 * u + Math.max(0, Math.round((36 * u - tw) / 2))
            if (neg) { for (var n = 0; n < 8 * u * u; n++) put(tx + n % (4 * u), 14 * u + Math.floor(n / (4 * u)), 1); tx += 6 * u }
            for (var a = 0; a < s.length; a++) { var g = DotFont.big[Number(s[a])]; for (var r = 0; r < 7; r++) for (var c = 0; c < 5; c++) if (g[r][c] === "#") for (var q = 0; q < z2 * z2; q++) put(tx + c * z2 + q % z2, 8 * u + r * z2 + Math.floor(q / z2), 1); tx += step }
            for (var w2 = 0; w2 < z2 * z2; w2++) put(tx + w2 % z2, 8 * u + Math.floor(w2 / z2), 2)
            if (both) word(f !== swapped ? "F" : "C", tx, 16 * u, 2)
            var td = days[0]
            if (td) {
                var hl = temp(td.hi) + "/" + temp(td.lo), pr = Math.round(td.p) + "%", gap = (wide(hl) > 19 * u ? 3 : 5) * u, total = wide(hl) + gap + wide(pr), bx = Math.min(27 * u + Math.max(0, Math.round((36 * u - total) / 2)), cols - 2 * u - total)
                word(hl, bx, 24 * u, 3); word(pr, bx + wide(hl) + gap, 24 * u, td.p >= 50 ? 2 : 3)
            }
            if (err) for (var e = 0; e < u * u; e++) put(cols - 3 * u + e % u, rows - 3 * u + Math.floor(e / u), 2)      // last update failed
        }
        var ch = []
        if (target.length !== t.length) { target = t; repaint(true); return }
        for (var i2 = 0; i2 < t.length; i2++) if (t[i2] !== target[i2]) ch.push(i2)
        if (!ch.length) return
        target = t; changed = changed.concat(ch); repaint(moved !== true || frame % 40 === 0)
    }
    readonly property bool moving: animate && !!cur && !week && ["sun", "rain", "snow", "storm"].concat(layout === "scene" ? ["partly", "moon"] : []).indexOf(kind(cur.c, cur.d)) >= 0
    Timer { interval: 260; repeat: true; running: root.moving; onTriggered: { root.frame = (root.frame + 1) % 840; root.draw(true) } }
    onWeekChanged: draw()
    onAnimateChanged: draw()

    fullRepresentation: Item {
        id: full
        Layout.preferredWidth: 416
        Layout.preferredHeight: 208
        Layout.minimumWidth: 200
        Layout.minimumHeight: 100
        // While you resize, the board keeps the dot size it had and is stretched to fit, and it's laid out and redrawn once
        // you stop (redrawing every dot on every step of a resize made it lag)
        readonly property real live: Math.min(width / root.cols, height / root.rows)
        property real pitch: 0
        onLiveChanged: if (pitch <= 0) pitch = live; else settle.restart()
        Timer { id: settle; interval: 150; onTriggered: full.pitch = full.live }
        Rectangle {
            id: board
            scale: full.pitch > 0 ? full.live / full.pitch : 1
            anchors.centerIn: parent
            width: full.pitch * root.cols; height: full.pitch * root.rows
            radius: root.round ? width / 2 : full.pitch * (root.dense ? 4.4 : 2.2)
            border.width: 1.5; border.color: look.edge
            color: look.boardColor(Plasmoid.configuration.backOpacity / 100)
            Accessible.role: Accessible.StaticText
            Accessible.name: root.cur ? root.place + ", " + Math.round(root.cur.t) + " degrees, " + root.words(root.cur.c).toLowerCase() : "Weather"
            Canvas {
                id: grid
                // drawn at the size it had when resizing stopped, and stretched to fit meanwhile (redrawing every dot on every
                // step of a resize made it lag)
                property size drawn: Qt.size(0, 0)
                width: drawn.width > 0 ? drawn.width : parent.width; height: drawn.height > 0 ? drawn.height : parent.height
                transformOrigin: Item.TopLeft; scale: drawn.width > 0 ? parent.width / drawn.width : 1
                Timer { id: gridSettle; interval: 150; onTriggered: grid.drawn = Qt.size(grid.parent.width, grid.parent.height) }
                Connections { target: grid.parent; function onWidthChanged() { gridSettle.restart() } function onHeightChanged() { gridSettle.restart() } }
                Connections { target: root; function onDarkChanged() { grid.requestPaint() } function onDenseChanged() { Qt.callLater(grid.requestPaint) } function onRoundChanged() { Qt.callLater(grid.requestPaint) } }
                visible: look.unlit && !root.round
                onPaint: {
                    var c = getContext("2d"), p = full.pitch / scale; c.reset(); c.fillStyle = look.gridInk
                    for (var y = 1; y < root.rows - 1; y++) for (var x = 1; x < root.cols - 1; x++) { c.beginPath(); c.arc((x + 0.5) * p, (y + 0.5) * p, p * 0.38, 0, 6.2832); c.fill() }
                }
                onWidthChanged: requestPaint()
            }
            Canvas {
                id: lit
                // drawn at the size it had when resizing stopped, and stretched to fit meanwhile (redrawing every dot on every
                // step of a resize made it lag)
                property size drawn: Qt.size(0, 0)
                width: drawn.width > 0 ? drawn.width : parent.width; height: drawn.height > 0 ? drawn.height : parent.height
                transformOrigin: Item.TopLeft; scale: drawn.width > 0 ? parent.width / drawn.width : 1
                Timer { id: litSettle; interval: 150; onTriggered: lit.drawn = Qt.size(lit.parent.width, lit.parent.height) }
                Connections { target: lit.parent; function onWidthChanged() { litSettle.restart() } function onHeightChanged() { litSettle.restart() } }
                property bool needAll: true
                Connections { target: root; function onAccentChanged() { lit.needAll = true; lit.requestPaint() } }
                Connections { target: look; function onFadedChanged() { lit.needAll = true; lit.requestPaint() } }
                function dot(c, i, p) {
                    var s = root.target[i]; if (!s) return
                    c.globalAlpha = s === 3 ? look.faded : s === 5 ? 0.15 : s === 6 ? 0.28 : s === 7 ? 0.7 : 1; c.fillStyle = s === 2 ? root.accent : look.ink
                    c.beginPath(); c.arc((i % root.cols + 0.5) * p, (Math.floor(i / root.cols) + 0.5) * p, p * 0.42, 0, 6.2832); c.fill()
                }
                onPaint: {
                    var c = getContext("2d"), p = width / root.cols
                    // a new screen or scale wipes the canvas: the faint mark left in the corner is gone then, so draw it all again
                    if (lit.needAll || c.getImageData(0, 0, 1, 1).data[3] === 0) {
                        c.reset(); c.globalAlpha = 1; c.fillStyle = "rgba(0,0,0,0.03)"; c.fillRect(0, 0, 2, 2)
                        for (var i = 0; i < root.target.length; i++) dot(c, i, p)
                        lit.needAll = root.target.length === 0; root.changed = []; return
                    }
                    for (var k = 0; k < root.changed.length; k++) { var j = root.changed[k]; c.clearRect(j % root.cols * p, Math.floor(j / root.cols) * p, p, p); dot(c, j, p) }
                    root.changed = []
                }
                onAvailableChanged: lit.needAll = true
                onWidthChanged: { lit.needAll = true; requestPaint() }
                onVisibleChanged: { lit.needAll = true; requestPaint() }
                Connections { target: root; function onDarkChanged() { lit.needAll = true; lit.requestPaint() } function onRepaint(all) { if (all) lit.needAll = true; lit.requestPaint() } }
            }
            TapHandler { acceptedButtons: Qt.LeftButton; onTapped: if (root.cur) root.week = !root.week }
        }
    }
}

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

// The Dot Board Clock's face. "Dense dots" (dense: true) is the same board with twice the dots each way: each digit
// pixel is a 4x4 group of dots instead of 2x2, the date uses a 5x7 font instead of 3x5, and the seconds track is two
// dots per second, two dots tall.
Item {
    id: root
    property bool dense: false
    readonly property int k: dense ? 2 : 1
    // what doesn't simply scale: where the date, the time and the track sit, and the grid's dot size
    readonly property var face: dense ? { dateX: 5, dateY: 4, ampmRight: 16, timeY: 16, trackY: 52, gridDot: 0.36 }
                                      : { dateX: 3, dateY: 2, ampmRight: 10, timeY: 10, trackY: 28, gridDot: 0.38 }

    // Boards follow the colour scheme: light text on dark, dark on light
    Item { id: scheme; Kirigami.Theme.inherit: false; Kirigami.Theme.colorSet: Kirigami.Theme.Window
        readonly property color bg: Kirigami.Theme.backgroundColor
        readonly property bool dark: 0.299 * bg.r + 0.587 * bg.g + 0.114 * bg.b < 0.5 }
    readonly property bool dark: scheme.dark
    readonly property color ink: dark ? "#f6f6f6" : "#1c1c1c"
    readonly property color edge: dark ? "#4a4a4a" : "#b8b8b8"
    readonly property color gridInk: dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(0, 0, 0, 0.09)
    function boardColor(o) { return dark ? Qt.rgba(0.047, 0.047, 0.047, o) : Qt.rgba(0.95, 0.95, 0.95, Math.min(1, o + 0.12)) }

    readonly property int cols: 64 * k
    readonly property int rows: 31 * k
    readonly property bool use24: Plasmoid.configuration.use24
    readonly property bool secs: Plasmoid.configuration.seconds
    onUse24Changed: tick()
    onSecsChanged: tick()

    // Dot states: 0 off, 1 white, 2 orange
    property var target: []
    property var shown: []      // brightness currently displayed, 0..1
    property var tint: []       // last lit state, so fading dots keep their colour
    property var changed: []    // indexes to redraw; empty = everything
    signal repaint()
    // The accent comes from the colour scheme, so a new accent shows without restarting the taskbar
    readonly property color accent: Kirigami.Theme.highlightColor
    onAccentChanged: { changed = []; repaint() }
    // The colon and the seconds track change every second, so they are separate dots: the canvas is only redrawn once a minute
    property int second: 0
    property int colonX: 0

    // the Dot Board Clock's own 5x7 digits, each pixel drawn as a 2k x 2k group of dots
    readonly property var big: [
        [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."], ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
        [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"], [".###.", "#...#", "....#", "..##.", "....#", "#...#", ".###."],
        ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."], ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
        [".###.", "#....", "#....", "####.", "#...#", "#...#", ".###."], ["#####", "....#", "...#.", "..#..", "..#..", "..#..", "..#.."],
        [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."], [".###.", "#...#", "#...#", ".####", "....#", "....#", ".###."]]
    // letters and figures for the date line: 3x5 on the regular board
    readonly property var small3: ({
        A: [".#.", "#.#", "###", "#.#", "#.#"], B: ["##.", "#.#", "##.", "#.#", "##."], C: [".##", "#..", "#..", "#..", ".##"], D: ["##.", "#.#", "#.#", "#.#", "##."],
        E: ["###", "#..", "##.", "#..", "###"], F: ["###", "#..", "##.", "#..", "#.."], G: [".##", "#..", "#.#", "#.#", ".##"], H: ["#.#", "#.#", "###", "#.#", "#.#"],
        I: ["###", ".#.", ".#.", ".#.", "###"], J: ["..#", "..#", "..#", "#.#", ".#."], L: ["#..", "#..", "#..", "#..", "###"], M: ["#.#", "###", "###", "#.#", "#.#"],
        N: ["###", "#.#", "#.#", "#.#", "#.#"], O: [".#.", "#.#", "#.#", "#.#", ".#."], P: ["##.", "#.#", "##.", "#..", "#.."], R: ["##.", "#.#", "##.", "#.#", "#.#"],
        S: [".##", "#..", ".#.", "..#", "##."], T: ["###", ".#.", ".#.", ".#.", ".#."], U: ["#.#", "#.#", "#.#", "#.#", "###"], V: ["#.#", "#.#", "#.#", "#.#", ".#."],
        W: ["#.#", "#.#", "###", "###", "#.#"], Y: ["#.#", "#.#", ".#.", ".#.", ".#."], "0": ["###", "#.#", "#.#", "#.#", "###"], "1": [".#.", "##.", ".#.", ".#.", "###"],
        "2": ["##.", "..#", ".#.", "#..", "###"], "3": ["##.", "..#", ".#.", "..#", "##."], "4": ["#.#", "#.#", "###", "..#", "..#"], "5": ["###", "#..", "##.", "..#", "##."],
        "6": [".##", "#..", "###", "#.#", "###"], "7": ["###", "..#", ".#.", ".#.", ".#."], "8": ["###", "#.#", "###", "#.#", "###"], "9": ["###", "#.#", "###", "..#", "##."] })
    // and 5x7 on the dense one
    readonly property var small5: ({
        A: [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"], B: ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
        C: [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."], D: ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
        E: ["#####", "#....", "#....", "####.", "#....", "#....", "#####"], F: ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
        G: [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".####"], H: ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
        I: [".###.", "..#..", "..#..", "..#..", "..#..", "..#..", ".###."], J: ["..###", "...#.", "...#.", "...#.", "...#.", "#..#.", ".##.."],
        L: ["#....", "#....", "#....", "#....", "#....", "#....", "#####"], M: ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
        N: ["#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#", "#...#"], O: [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
        P: ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."], R: ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
        S: [".###.", "#...#", "#....", ".###.", "....#", "#...#", ".###."], T: ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
        U: ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."], V: ["#...#", "#...#", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
        W: ["#...#", "#...#", "#...#", "#.#.#", "#.#.#", "#.#.#", ".#.#."], Y: ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."],
        "0": [".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."], "1": ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
        "2": [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"], "3": [".###.", "#...#", "....#", "..##.", "....#", "#...#", ".###."],
        "4": ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."], "5": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
        "6": [".###.", "#....", "#....", "####.", "#...#", "#...#", ".###."], "7": ["#####", "....#", "...#.", "..#..", "..#..", "..#..", "..#.."],
        "8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."], "9": [".###.", "#...#", "#...#", ".####", "....#", "....#", ".###."] })

    function tick() {
        var t = new Array(cols * rows).fill(0), d = new Date(), font = dense ? small5 : small3, gw = font.A[0].length, gh = font.A.length
        function put(x, y, s) { if (x >= 0 && y >= 0 && x < cols && y < rows) t[y * cols + x] = s }
        function word(str, x, y, s) {
            for (var i = 0; i < str.length; i++) { var g = font[str[i]]; if (g) for (var r = 0; r < gh; r++) for (var c = 0; c < gw; c++) if (g[r][c] === "#") put(x + i * (gw + 1) + c, y + r, s) }
        }
        var en = Qt.locale("en_US")
        word(d.toLocaleDateString(en, "ddd d MMM").toUpperCase(), face.dateX, face.dateY, 1)
        if (!use24) word(d.getHours() < 12 ? "AM" : "PM", cols - face.ampmRight, face.dateY, 2)
        // the time: digits 10k dots wide with 2k between them, and the colon (2k wide) in a 4k gap
        var h = use24 ? d.getHours() : (d.getHours() % 12 || 12), m = d.getMinutes(), px = 2 * k
        var hs = use24 ? String(h).padStart(2, "0") : String(h), ms = String(m).padStart(2, "0")
        var w = hs.length * 12 * k + 26 * k, x = Math.round((cols - w) / 2)
        function digit(n) { var g = big[n]; for (var r = 0; r < 7; r++) for (var c = 0; c < 5; c++) if (g[r][c] === "#") for (var q = 0; q < px * px; q++) put(x + c * px + q % px, face.timeY + r * px + Math.floor(q / px), 1); x += 12 * k }
        for (var a = 0; a < hs.length; a++) digit(Number(hs[a]))
        colonX = x; second = d.getSeconds()
        x += 4 * k
        for (var b = 0; b < 2; b++) digit(Number(ms[b]))
        target = t
        if (shown.length !== t.length) { shown = t.map(v => v ? 1 : 0); tint = t.slice(); changed = []; repaint() } else fade.start()
    }
    function step() {
        var busy = false, ch = []
        for (var i = 0; i < target.length; i++) {
            var goal = target[i] ? 1 : 0
            if (target[i] && tint[i] !== target[i]) { tint[i] = target[i]; ch.push(i) }
            if (shown[i] !== goal) { ch.push(i); shown[i] += goal > shown[i] ? 0.5 : -0.5; if (shown[i] !== goal) busy = true }
        }
        changed = changed.concat(ch)
        if (ch.length) repaint()
        if (!busy) fade.stop()
    }
    Timer { id: fade; interval: 60; repeat: true; onTriggered: root.step() }
    // Re-aligns to the start of each second (or minute when the track is off); the board itself only changes once a minute
    property int lastMinute: -1
    Timer {
        id: clock
        running: true; repeat: false; interval: 10
        onTriggered: {
            var n = new Date()
            if (n.getMinutes() !== root.lastMinute || root.target.length === 0) { root.lastMinute = n.getMinutes(); root.tick() } else root.second = n.getSeconds()
            interval = (root.secs ? 1000 : (60 - n.getSeconds()) * 1000) - n.getMilliseconds() + 5; start()
        }
    }

    Item {
        id: full
        anchors.fill: parent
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
            radius: full.pitch * 2.2 * root.k
            border.width: 1.5; border.color: root.edge
            color: root.boardColor(Plasmoid.configuration.backOpacity / 100)
            // Both canvases are drawn at the size they had when resizing stopped, and stretched to fit meanwhile
            component Settled: Canvas {
                id: cv
                property size drawn: Qt.size(0, 0)
                width: drawn.width > 0 ? drawn.width : parent.width; height: drawn.height > 0 ? drawn.height : parent.height
                transformOrigin: Item.TopLeft; scale: drawn.width > 0 ? parent.width / drawn.width : 1
                Timer { id: cvSettle; interval: 150; onTriggered: cv.drawn = Qt.size(cv.parent.width, cv.parent.height) }
                Connections { target: cv.parent; function onWidthChanged() { cvSettle.restart() } function onHeightChanged() { cvSettle.restart() } }
            }
            Settled {
                id: grid
                Connections { target: root; function onDarkChanged() { grid.requestPaint() } }
                visible: Plasmoid.configuration.grid
                onPaint: {
                    var c = getContext("2d"), p = full.pitch / scale, e = root.k; c.reset(); c.fillStyle = root.gridInk
                    for (var y = e; y < root.rows - e; y++) for (var x = e; x < root.cols - e; x++) { c.beginPath(); c.arc((x + 0.5) * p, (y + 0.5) * p, p * root.face.gridDot, 0, 6.2832); c.fill() }
                }
                onWidthChanged: requestPaint()
            }
            Settled {
                id: lit
                property bool needAll: true
                function dot(c, i, p) {
                    var v = root.shown[i]; if (v <= 0) return
                    c.globalAlpha = v; c.fillStyle = root.tint[i] === 2 ? root.accent : root.ink
                    c.beginPath(); c.arc((i % root.cols + 0.5) * p, (Math.floor(i / root.cols) + 0.5) * p, p * 0.42, 0, 6.2832); c.fill()
                }
                onPaint: {
                    var c = getContext("2d"), p = width / root.cols
                    if (lit.needAll) { c.reset(); for (var i = 0; i < root.shown.length; i++) dot(c, i, p); lit.needAll = root.shown.length === 0; root.changed = []; return }
                    for (var n = 0; n < root.changed.length; n++) {
                        var j = root.changed[n], x = j % root.cols, y = Math.floor(j / root.cols)
                        c.clearRect(x * p, y * p, p, p); dot(c, j, p)
                    }
                    root.changed = []
                }
                onAvailableChanged: lit.needAll = true
                onWidthChanged: { lit.needAll = true; requestPaint() }
                onVisibleChanged: { lit.needAll = true; requestPaint() }
                Connections { target: root; function onDarkChanged() { lit.needAll = true; lit.requestPaint() } }
                Connections { target: root; function onRepaint() { if (root.changed.length === 0) lit.needAll = true; lit.requestPaint() } }
            }
            component Dot: Rectangle {
                property int col: 0
                property int row: 0
                readonly property real p: full.pitch
                width: p * 0.84; height: width; radius: width / 2
                x: (col + 0.08) * p; y: (row + 0.08) * p
            }
            // the colon: two 2k x 2k blocks, blinking with the seconds
            Item {
                anchors.fill: parent
                visible: !root.secs || root.second % 2 === 0
                Repeater {
                    model: 8 * root.k * root.k
                    Dot { required property int index; readonly property int px: 2 * root.k
                          col: root.colonX + index % px; row: root.face.timeY + (index < px * px ? 2 * px : 4 * px) + Math.floor(index % (px * px) / px); color: root.accent }
                }
            }
            // the seconds track: k dots per second, k dots tall
            Repeater {
                model: root.secs ? 60 * root.k * root.k : 0
                Dot { required property int index; readonly property int s: Math.floor(index % (60 * root.k) / root.k)
                      col: 2 * root.k + index % (60 * root.k); row: root.face.trackY + Math.floor(index / (60 * root.k)); visible: s <= root.second; color: s === root.second ? root.accent : root.ink }
            }
        }
    }
}

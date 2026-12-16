import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

// The Dot Board Clock's "Dense dots" face, four times the dots: the same digits, each pixel drawn as 4x4 dots, a 5x7 dot font for the
// date, and two dots per second on the track (two dots tall).
Item {
    id: root

    // Boards follow the colour scheme: light text on dark, dark on light
    Item { id: scheme; Kirigami.Theme.inherit: false; Kirigami.Theme.colorSet: Kirigami.Theme.Window
        readonly property color bg: Kirigami.Theme.backgroundColor
        readonly property bool dark: 0.299 * bg.r + 0.587 * bg.g + 0.114 * bg.b < 0.5 }
    readonly property bool dark: scheme.dark
    readonly property color ink: dark ? "#f6f6f6" : "#1c1c1c"
    readonly property color edge: dark ? "#4a4a4a" : "#b8b8b8"
    readonly property color gridInk: dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(0, 0, 0, 0.09)
    function boardColor(o) { return dark ? Qt.rgba(0.047, 0.047, 0.047, o) : Qt.rgba(0.95, 0.95, 0.95, Math.min(1, o + 0.12)) }

    readonly property int cols: 128
    readonly property int rows: 62
            readonly property int timeY: 16
    readonly property int trackY: 52      // the seconds track's top row (it's two dots tall)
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
    readonly property color accent: Kirigami.Theme.highlightColor
    onAccentChanged: { changed = []; repaint() }
    // The colon and the seconds track change every second, so they are separate dots: the canvas is only redrawn once a minute
    property int second: 0
    property int colonX: 0

    // the Dot Board Clock's own 5x7 digits; here each of their pixels is a 4x4 group of dots (2x2 on the original board)
    readonly property var big: [
        [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."], ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
        [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"], [".###.", "#...#", "....#", "..##.", "....#", "#...#", ".###."],
        ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."], ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
        [".###.", "#....", "#....", "####.", "#...#", "#...#", ".###."], ["#####", "....#", "...#.", "..#..", "..#..", "..#..", "..#.."],
        [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."], [".###.", "#...#", "#...#", ".####", "....#", "....#", ".###."]]
    // 5x7 letters and figures for the date line
    readonly property var small: ({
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
        var t = new Array(cols * rows).fill(0), d = new Date()
        function put(x, y, s) { if (x >= 0 && y >= 0 && x < cols && y < rows) t[y * cols + x] = s }
        function word(str, x, y, s) {
            for (var i = 0; i < str.length; i++) { var g = small[str[i]]; if (g) for (var r = 0; r < 7; r++) for (var c = 0; c < 5; c++) if (g[r][c] === "#") put(x + i * 6 + c, y + r, s) }
        }
        var en = Qt.locale("en_US")
        word(d.toLocaleDateString(en, "ddd d MMM").toUpperCase(), 5, 4, 1)
        if (!use24) word(d.getHours() < 12 ? "AM" : "PM", cols - 16, 4, 2)
        var h = use24 ? d.getHours() : (d.getHours() % 12 || 12), m = d.getMinutes()
        var hs = use24 ? String(h).padStart(2, "0") : String(h), ms = String(m).padStart(2, "0")
        var w = hs.length * 24 + 8 + 48 - 4, x = Math.round((cols - w) / 2)
        function digit(n) { var g = big[n]; for (var r = 0; r < 7; r++) for (var c = 0; c < 5; c++) if (g[r][c] === "#") for (var q = 0; q < 16; q++) put(x + c * 4 + q % 4, timeY + r * 4 + (q >> 2), 1); x += 24 }
        for (var a = 0; a < hs.length; a++) digit(Number(hs[a]))
        colonX = x; second = d.getSeconds()
        x += 8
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
            radius: full.pitch * 4.4
            border.width: 1.5; border.color: root.edge
            color: root.boardColor(Plasmoid.configuration.backOpacity / 100)
            Canvas {
                id: grid
                // drawn at the size it had when resizing stopped, and stretched to fit meanwhile (redrawing every dot on every
                // step of a resize made it lag)
                property size drawn: Qt.size(0, 0)
                width: drawn.width > 0 ? drawn.width : parent.width; height: drawn.height > 0 ? drawn.height : parent.height
                transformOrigin: Item.TopLeft; scale: drawn.width > 0 ? parent.width / drawn.width : 1
                Timer { id: gridSettle; interval: 150; onTriggered: grid.drawn = Qt.size(grid.parent.width, grid.parent.height) }
                Connections { target: grid.parent; function onWidthChanged() { gridSettle.restart() } function onHeightChanged() { gridSettle.restart() } }
                Connections { target: root; function onDarkChanged() { grid.requestPaint() } }
                visible: Plasmoid.configuration.grid
                onPaint: {
                    var c = getContext("2d"), p = full.pitch / scale; c.reset(); c.fillStyle = root.gridInk
                    for (var y = 2; y < root.rows - 2; y++) for (var x = 2; x < root.cols - 2; x++) { c.beginPath(); c.arc((x + 0.5) * p, (y + 0.5) * p, p * 0.36, 0, 6.2832); c.fill() }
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
                function dot(c, i, p) {
                    var v = root.shown[i]; if (v <= 0) return
                    c.globalAlpha = v; c.fillStyle = root.tint[i] === 2 ? root.accent : root.ink
                    c.beginPath(); c.arc((i % root.cols + 0.5) * p, (Math.floor(i / root.cols) + 0.5) * p, p * 0.42, 0, 6.2832); c.fill()
                }
                onPaint: {
                    var c = getContext("2d"), p = width / root.cols
                    if (lit.needAll) { c.reset(); for (var i = 0; i < root.shown.length; i++) dot(c, i, p); lit.needAll = root.shown.length === 0; root.changed = []; return }
                    for (var k = 0; k < root.changed.length; k++) {
                        var j = root.changed[k], x = j % root.cols, y = Math.floor(j / root.cols)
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
            // the colon: two 4x4 blocks, blinking with the seconds
            Item {
                anchors.fill: parent
                visible: !root.secs || root.second % 2 === 0
                Repeater { model: 32; Dot { required property int index; col: root.colonX + index % 4; row: root.timeY + (index < 16 ? 8 : 16) + Math.floor(index % 16 / 4); color: root.accent } }
            }
            // the seconds track: two dots per second, two dots tall
            Repeater {
                model: root.secs ? 240 : 0
                Dot { required property int index; readonly property int s: (index % 120) >> 1; col: 4 + index % 120; row: root.trackY + (index >= 120 ? 1 : 0); visible: s <= root.second; color: s === root.second ? root.accent : root.ink }
            }
        }
    }
}

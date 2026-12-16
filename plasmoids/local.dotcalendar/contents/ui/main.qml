import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

// The month on an LED board, in the same dots as the clock board. Today is lit in the accent colour.
// "Dense dots" doubles the dots each way (as on the Dense Dot Clock) and uses its finer 5x7 lettering.
PlasmoidItem {
    id: root
    Item { id: scheme; Kirigami.Theme.inherit: false; Kirigami.Theme.colorSet: Kirigami.Theme.Window
        readonly property color bg: Kirigami.Theme.backgroundColor
        readonly property bool dark: 0.299 * bg.r + 0.587 * bg.g + 0.114 * bg.b < 0.5 }
    readonly property bool dark: scheme.dark
    readonly property color ink: dark ? "#f6f6f6" : "#1c1c1c"
    readonly property color edge: dark ? "#4a4a4a" : "#b8b8b8"
    readonly property color gridInk: dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(0, 0, 0, 0.09)
    readonly property color accent: Kirigami.Theme.highlightColor
    function boardColor(o) { return dark ? Qt.rgba(0.047, 0.047, 0.047, o) : Qt.rgba(0.95, 0.95, 0.95, Math.min(1, o + 0.12)) }
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property bool dense: Plasmoid.configuration.dense
    readonly property int cols: dense ? 148 : 74
    readonly property int rows: dense ? 104 : 52
    readonly property bool monday: Plasmoid.configuration.mondayFirst
    property date today: new Date()
    property var dots: []          // 0 off, 1 lit, 2 accent, 3 dim
    onMondayChanged: build()
    onDenseChanged: Qt.callLater(build)    // after the board has both its new width and height
    onTodayChanged: build()
    onAccentChanged: build()
    onDarkChanged: build()
    // checks once a minute whether the day has changed
    Timer { interval: 60000; repeat: true; running: true; onTriggered: { var d = new Date(); if (d.getDate() !== root.today.getDate()) root.today = d } }

    readonly property var small: ({
        A: ".#.#.#####.##.#", B: "##.#.###.#.###.", C: ".###..#..#...##", D: "##.#.##.##.###.", E: "####..##.#..###", F: "####..##.#..#..",
        G: ".###..#.##.#.##", H: "#.##.#####.##.#", I: "###.#..#..#.###", J: "..#..#..##.#.#.", L: "#..#..#..#..###", M: "#.########.##.#", N: "####.##.##.##.#",
        O: ".#.#.##.##.#.#.", P: "##.#.###.#..#..", R: "##.#.###.#.##.#", S: ".###...#...###.", T: "###.#..#..#..#.", U: "#.##.##.##.####", V: "#.##.##.##.#.#.",
        W: "#.##.########.#", Y: "#.##.#.#..#..#.", "0": "####.##.##.####", "1": ".#.##..#..#.###", "2": "##...#.#.#..###", "3": "##...#.#...###.",
        "4": "#.##.####..#..#", "5": "####..##...###.", "6": ".###..####.####", "7": "###..#.#..#..#.", "8": "####.#####.####", "9": "####.####..###.", " ": "..............." })
    // the Dense Dot Clock's 5x7 letters, for dense dots
    readonly property var fine: ({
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
    function build() {
        if (dense) { buildDense(); return }
        var t = new Array(cols * rows).fill(0), d = today
        function put(x, y, s) { if (x >= 0 && y >= 0 && x < cols && y < rows) t[y * cols + x] = s }
        function word(str, x, y, s) { for (var i = 0; i < str.length; i++) { var g = small[str[i]]; if (g) for (var k = 0; k < 15; k++) if (g[k] === "#") put(x + i * 4 + k % 3, y + Math.floor(k / 3), s) } }
        var names = ["JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE", "JULY", "AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER"]
        word(names[d.getMonth()], 2, 1, 1)
        var yr = String(d.getFullYear()); word(yr, cols - 2 - yr.length * 4 + 1, 1, 2)
        var heads = monday ? "MTWTFSS" : "SMTWTFS"
        for (var c = 0; c < 7; c++) word(heads[c], 2 + c * 10 + 3, 8, 3)
        var first = new Date(d.getFullYear(), d.getMonth(), 1), days = new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate()
        var off = (first.getDay() + (monday ? 6 : 0)) % 7
        for (var n = 1; n <= days; n++) {
            var i = off + n - 1, col = i % 7, wk = Math.floor(i / 7), s = n === d.getDate() ? 2 : ((monday ? col >= 5 : (col === 0 || col === 6)) ? 3 : 1)
            var str = String(n), x = 2 + col * 10 + (str.length === 1 ? 3 : 1)
            word(str, x, 15 + wk * 6, s)
            if (n === d.getDate()) for (var u = 0; u < 8; u++) put(2 + col * 10 + 1 + u - (str.length === 1 ? 0 : 0), 15 + wk * 6 + 5, 2)    // underline today
        }
        dots = t
    }
    function buildDense() {
        var t = new Array(cols * rows).fill(0), d = today
        function put(x, y, s) { if (x >= 0 && y >= 0 && x < cols && y < rows) t[y * cols + x] = s }
        function word(str, x, y, s, k) {         // k: each letter pixel drawn k x k dots
            for (var i = 0; i < str.length; i++) { var g = fine[str[i]]; if (g) for (var r = 0; r < 7; r++) for (var c = 0; c < 5; c++) if (g[r][c] === "#")
                for (var a = 0; a < k; a++) for (var b = 0; b < k; b++) put(x + (i * 6 + c) * k + b, y + r * k + a, s) }
        }
        var names = ["JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE", "JULY", "AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER"]
        word(names[d.getMonth()], 5, 4, 1, 2)
        var yr = String(d.getFullYear()); word(yr, cols - 5 - yr.length * 6 + 1, 11, 2, 1)
        var heads = monday ? "MTWTFSS" : "SMTWTFS"
        for (var c = 0; c < 7; c++) word(heads[c], 4 + c * 20 + 7, 23, 3, 1)
        var first = new Date(d.getFullYear(), d.getMonth(), 1), days = new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate()
        var off = (first.getDay() + (monday ? 6 : 0)) % 7
        for (var n = 1; n <= days; n++) {
            var i = off + n - 1, col = i % 7, wk = Math.floor(i / 7), s = n === d.getDate() ? 2 : ((monday ? col >= 5 : (col === 0 || col === 6)) ? 3 : 1)
            var str = String(n), w = str.length * 6 - 1, x = 4 + col * 20 + Math.floor((20 - w) / 2), y = 34 + wk * 11
            word(str, x, y, s, 1)
            if (n === d.getDate()) for (var u = -1; u <= w; u++) put(x + u, y + 8, 2)     // underline today
        }
        dots = t
    }
    Component.onCompleted: build()

    fullRepresentation: Item {
        id: full
        Layout.preferredWidth: 481
        Layout.preferredHeight: 338
        Layout.minimumWidth: 200
        Layout.minimumHeight: 160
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
            radius: full.pitch * (root.dense ? 4.4 : 2.2)
            border.width: 1.5; border.color: root.edge
            color: root.boardColor(Plasmoid.configuration.backOpacity / 100)
            Canvas {
                id: face
                // drawn at the size it had when resizing stopped, and stretched to fit meanwhile (redrawing every dot on every
                // step of a resize made it lag)
                property size drawn: Qt.size(0, 0)
                width: drawn.width > 0 ? drawn.width : parent.width; height: drawn.height > 0 ? drawn.height : parent.height
                transformOrigin: Item.TopLeft; scale: drawn.width > 0 ? parent.width / drawn.width : 1
                Timer { id: faceSettle; interval: 150; onTriggered: face.drawn = Qt.size(face.parent.width, face.parent.height) }
                Connections { target: face.parent; function onWidthChanged() { faceSettle.restart() } function onHeightChanged() { faceSettle.restart() } }
                property var dots: root.dots
                onDotsChanged: requestPaint()
                onWidthChanged: requestPaint()
                onPaint: {
                    var c = getContext("2d"), p = full.pitch / scale, showGrid = Plasmoid.configuration.grid; c.reset()
                    for (var y = 1; y < root.rows - 1; y++) for (var x = 1; x < root.cols - 1; x++) {
                        var s = root.dots[y * root.cols + x] || 0
                        if (!s && !showGrid) continue
                        c.globalAlpha = s === 3 ? 0.45 : 1
                        c.fillStyle = s === 2 ? root.accent : s ? root.ink : root.gridInk
                        c.beginPath(); c.arc((x + 0.5) * p, (y + 0.5) * p, p * (s ? 0.42 : 0.38), 0, 6.2832); c.fill()
                    }
                }
            }
        }
    }
}
